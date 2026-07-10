import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Points at your Django backend. Override at build/run time with:
///   flutter run --dart-define=API_BASE_URL=http://localhost:8000/api
/// Defaults to localhost, which is correct for Windows/macOS/Linux desktop
/// and Chrome. Override per-target as needed:
/// - Android emulator -> http://10.0.2.2:8000/api
/// - iOS simulator / desktop / web -> http://127.0.0.1:8000/api (or localhost)
/// - Physical device -> http://<your-computer-lan-ip>:8000/api
class ApiConfig {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000/api',
  );
}

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

/// Thin wrapper around Dio that attaches the JWT access token to every
/// request and transparently refreshes it on a 401.
class ApiClient {
  ApiClient._internal() {
    _dio = Dio(BaseOptions(
      baseUrl: ApiConfig.baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
    ));

    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await _storage.read(key: 'access_token');
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onError: (error, handler) async {
        if (error.response?.statusCode == 401) {
          final refreshed = await _tryRefreshToken();
          if (refreshed) {
            final req = error.requestOptions;
            final token = await _storage.read(key: 'access_token');
            req.headers['Authorization'] = 'Bearer $token';
            try {
              final response = await _dio.fetch(req);
              return handler.resolve(response);
            } catch (e) {
              return handler.next(error);
            }
          }
        }
        handler.next(error);
      },
    ));
  }

  static final ApiClient instance = ApiClient._internal();
  late final Dio _dio;
  final _storage = const FlutterSecureStorage();

  Dio get dio => _dio;

  Future<bool> _tryRefreshToken() async {
    final refresh = await _storage.read(key: 'refresh_token');
    if (refresh == null) return false;
    try {
      final response = await Dio(BaseOptions(baseUrl: ApiConfig.baseUrl))
          .post('/auth/refresh/', data: {'refresh': refresh});
      final newAccess = response.data['access'];
      await _storage.write(key: 'access_token', value: newAccess);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> saveTokens({required String access, required String refresh}) async {
    await _storage.write(key: 'access_token', value: access);
    await _storage.write(key: 'refresh_token', value: refresh);
  }

  Future<void> clearTokens() async {
    await _storage.delete(key: 'access_token');
    await _storage.delete(key: 'refresh_token');
  }

  Future<bool> hasSession() async {
    try {
      final token = await _storage.read(key: 'access_token');
      return token != null;
    } catch (_) {
      return false;
    }
  }

  /// Converts Dio errors into a friendlier ApiException with the server's
  /// message when available.
  Never handleError(DioException e) {
    final data = e.response?.data;
    String message = 'Something went wrong. Please try again.';
    if (data is Map) {
      if (data['detail'] != null) {
        message = data['detail'].toString();
      } else {
        final firstKey = data.keys.isNotEmpty ? data.keys.first : null;
        if (firstKey != null) {
          final val = data[firstKey];
          message = val is List ? val.join(', ') : val.toString();
        }
      }
    } else if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.connectionError) {
      message = 'Could not reach the server. Check your connection and the API URL.';
    }
    throw ApiException(message, statusCode: e.response?.statusCode);
  }
}