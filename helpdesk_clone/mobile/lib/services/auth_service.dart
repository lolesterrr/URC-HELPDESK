import 'package:dio/dio.dart';

import '../models/user.dart';
import 'api_client.dart';

class AuthService {
  final _api = ApiClient.instance;

  Future<AppUser> login(String username, String password) async {
    try {
      final response = await _api.dio.post('/auth/login/', data: {
        'username': username,
        'password': password,
      });
      await _api.saveTokens(
        access: response.data['access'],
        refresh: response.data['refresh'],
      );
      return fetchMe();
    } on DioException catch (e) {
      _api.handleError(e);
    }
  }

  Future<AppUser> register({
    required String username,
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    String role = 'customer',
  }) async {
    try {
      await _api.dio.post('/auth/register/', data: {
        'username': username,
        'email': email,
        'password': password,
        'first_name': firstName,
        'last_name': lastName,
        'role': role,
      });
      return login(username, password);
    } on DioException catch (e) {
      _api.handleError(e);
    }
  }

  Future<AppUser> fetchMe() async {
    try {
      final response = await _api.dio.get('/auth/me/');
      return AppUser.fromJson(response.data);
    } on DioException catch (e) {
      _api.handleError(e);
    }
  }

  Future<bool> hasSession() => _api.hasSession();

  Future<void> logout() => _api.clearTokens();
}
