import 'package:flutter/foundation.dart';

import '../models/lookups.dart';
import '../models/ticket.dart';
import '../services/api_client.dart';
import '../services/ticket_service.dart';

class TicketProvider extends ChangeNotifier {
  final _service = TicketService();

  List<TicketSummary> tickets = [];
  List<TicketStatus> statuses = [];
  List<TicketPriority> priorities = [];
  List<TicketType> types = [];
  List<Team> teams = [];

  int? filterStatus;
  int? filterPriority;
  String search = '';

  bool isLoading = false;
  bool isLoadingLookups = false;
  String? errorMessage;

  Future<void> loadLookups() async {
    isLoadingLookups = true;
    notifyListeners();
    try {
      statuses = await _service.listStatuses();
      priorities = await _service.listPriorities();
      types = await _service.listTypes();
      teams = await _service.listTeams();
    } catch (e) {
      errorMessage = e is ApiException ? e.message : 'Failed to load lookups.';
    } finally {
      isLoadingLookups = false;
      notifyListeners();
    }
  }

  Future<void> loadTickets() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      final result = await _service.listTickets(
        status: filterStatus,
        priority: filterPriority,
        search: search,
      );
      tickets = result.results;
    } catch (e) {
      errorMessage = e is ApiException ? e.message : 'Failed to load tickets.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void setStatusFilter(int? status) {
    filterStatus = status;
    loadTickets();
  }

  void setPriorityFilter(int? priority) {
    filterPriority = priority;
    loadTickets();
  }

  void setSearch(String value) {
    search = value;
    loadTickets();
  }

  Future<TicketDetail> getTicket(int id) => _service.getTicket(id);

  Future<TicketDetail> createTicket({
    required String subject,
    required String description,
    int? ticketType,
    int? team,
    String raisedByName = '',
    String raisedByEmail = '',
  }) async {
    final defaultStatus = statuses.isNotEmpty ? statuses.first.id : 1;
    final defaultPriority = priorities.isNotEmpty ? priorities.first.id : 1;
    final ticket = await _service.createTicket(
      subject: subject,
      description: description,
      status: defaultStatus,
      priority: defaultPriority,
      ticketType: ticketType,
      team: team,
      raisedByName: raisedByName,
      raisedByEmail: raisedByEmail,
    );
    await loadTickets();
    return ticket;
  }

  Future<void> updateStatus(int ticketId, int statusId) async {
    await _service.updateTicketStatus(ticketId, statusId);
    await loadTickets();
  }

  Future<TicketComment> addComment(int ticketId, String content, {bool isCustomerReply = true}) {
    return _service.addComment(ticketId, content, isCustomerReply: isCustomerReply);
  }

  Future<Map<String, dynamic>> getDashboard() => _service.getDashboard();
}
