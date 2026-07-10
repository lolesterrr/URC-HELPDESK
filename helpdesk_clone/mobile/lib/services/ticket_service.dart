import 'package:dio/dio.dart';

import '../models/lookups.dart';
import '../models/ticket.dart';
import 'api_client.dart';

class PagedResult<T> {
  final int count;
  final List<T> results;
  PagedResult(this.count, this.results);
}

class TicketService {
  final _api = ApiClient.instance;

  Future<PagedResult<TicketSummary>> listTickets({
    int? status,
    int? priority,
    String? search,
    int page = 1,
  }) async {
    try {
      final response = await _api.dio.get('/tickets/', queryParameters: {
        if (status != null) 'status': status,
        if (priority != null) 'priority': priority,
        if (search != null && search.isNotEmpty) 'search': search,
        'page': page,
      });
      final data = response.data;
      final results = (data['results'] as List)
          .map((j) => TicketSummary.fromJson(j))
          .toList();
      return PagedResult(data['count'], results);
    } on DioException catch (e) {
      _api.handleError(e);
    }
  }

  Future<TicketDetail> getTicket(int id) async {
    try {
      final response = await _api.dio.get('/tickets/$id/');
      return TicketDetail.fromJson(response.data);
    } on DioException catch (e) {
      _api.handleError(e);
    }
  }

  Future<TicketDetail> createTicket({
    required String subject,
    required String description,
    required int status,
    required int priority,
    int? ticketType,
    int? team,
    String raisedByName = '',
    String raisedByEmail = '',
  }) async {
    try {
      final response = await _api.dio.post('/tickets/', data: {
        'subject': subject,
        'description': description,
        'status': status,
        'priority': priority,
        if (ticketType != null) 'ticket_type': ticketType,
        if (team != null) 'team': team,
        'raised_by_name': raisedByName,
        'raised_by_email': raisedByEmail,
      });
      return getTicket(response.data['id']);
    } on DioException catch (e) {
      _api.handleError(e);
    }
  }

  Future<void> updateTicketStatus(int ticketId, int statusId) async {
    try {
      await _api.dio.patch('/tickets/$ticketId/', data: {'status': statusId});
    } on DioException catch (e) {
      _api.handleError(e);
    }
  }

  Future<void> assignTicket(int ticketId, int? userId) async {
    try {
      await _api.dio.post('/tickets/$ticketId/assign/', data: {'assigned_to': userId});
    } on DioException catch (e) {
      _api.handleError(e);
    }
  }

  Future<TicketComment> addComment(int ticketId, String content, {bool isCustomerReply = true}) async {
    try {
      final response = await _api.dio.post('/tickets/$ticketId/comments/', data: {
        'content': content,
        'is_customer_reply': isCustomerReply,
      });
      return TicketComment.fromJson(response.data);
    } on DioException catch (e) {
      _api.handleError(e);
    }
  }

  Future<void> submitFeedback(int ticketId, int rating, String text) async {
    try {
      await _api.dio.post('/tickets/$ticketId/feedback/', data: {
        'feedback_rating': rating,
        'feedback_text': text,
      });
    } on DioException catch (e) {
      _api.handleError(e);
    }
  }

  Future<List<TicketStatus>> listStatuses() async {
    try {
      final response = await _api.dio.get('/statuses/');
      return _unwrap(response.data).map((j) => TicketStatus.fromJson(j)).toList();
    } on DioException catch (e) {
      _api.handleError(e);
    }
  }

  Future<List<TicketPriority>> listPriorities() async {
    try {
      final response = await _api.dio.get('/priorities/');
      return _unwrap(response.data).map((j) => TicketPriority.fromJson(j)).toList();
    } on DioException catch (e) {
      _api.handleError(e);
    }
  }

  Future<List<TicketType>> listTypes() async {
    try {
      final response = await _api.dio.get('/ticket-types/');
      return _unwrap(response.data).map((j) => TicketType.fromJson(j)).toList();
    } on DioException catch (e) {
      _api.handleError(e);
    }
  }

  Future<List<Team>> listTeams() async {
    try {
      final response = await _api.dio.get('/teams/');
      return _unwrap(response.data).map((j) => Team.fromJson(j)).toList();
    } on DioException catch (e) {
      _api.handleError(e);
    }
  }

  Future<Map<String, dynamic>> getDashboard() async {
    try {
      final response = await _api.dio.get('/dashboard/');
      return response.data;
    } on DioException catch (e) {
      _api.handleError(e);
    }
  }

  List<dynamic> _unwrap(dynamic data) {
    if (data is Map && data.containsKey('results')) return data['results'];
    return data as List;
  }
}
