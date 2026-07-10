import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:timeago/timeago.dart' as timeago;

import '../models/ticket.dart';
import '../providers/auth_provider.dart';
import '../providers/ticket_provider.dart';
import '../services/api_client.dart';
import '../widgets/color_chip.dart';

class TicketDetailScreen extends StatefulWidget {
  final int ticketId;
  const TicketDetailScreen({super.key, required this.ticketId});

  @override
  State<TicketDetailScreen> createState() => _TicketDetailScreenState();
}

class _TicketDetailScreenState extends State<TicketDetailScreen> {
  TicketDetail? _ticket;
  bool _loading = true;
  String? _error;
  final _replyController = TextEditingController();
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _replyController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final tp = context.read<TicketProvider>();
      final ticket = await tp.getTicket(widget.ticketId);
      setState(() => _ticket = ticket);
    } catch (e) {
      setState(() => _error = e is ApiException ? e.message : 'Failed to load ticket.');
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _sendReply() async {
    if (_replyController.text.trim().isEmpty) return;
    setState(() => _sending = true);
    try {
      final tp = context.read<TicketProvider>();
      final auth = context.read<AuthProvider>();
      await tp.addComment(
        widget.ticketId,
        _replyController.text.trim(),
        isCustomerReply: !(auth.currentUser?.isAgent ?? false) || true,
      );
      _replyController.clear();
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e is ApiException ? e.message : 'Could not send reply.')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _changeStatus(int statusId) async {
    final tp = context.read<TicketProvider>();
    try {
      await tp.updateStatus(widget.ticketId, statusId);
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e is ApiException ? e.message : 'Could not update status.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final tp = context.watch<TicketProvider>();
    final isAgent = auth.currentUser?.isAgent ?? false;

    return Scaffold(
      appBar: AppBar(
        title: Text(_ticket != null ? '#${_ticket!.id}' : 'Ticket'),
        actions: [
          if (isAgent && _ticket != null)
            PopupMenuButton<int>(
              icon: const Icon(Icons.sync_alt),
              tooltip: 'Change status',
              onSelected: _changeStatus,
              itemBuilder: (context) => tp.statuses
                  .map((s) => PopupMenuItem(value: s.id, child: Text(s.name)))
                  .toList(),
            ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(child: Text(_error!))
                : _buildContent(context, _ticket!),
      ),
    );
  }

  Widget _buildContent(BuildContext context, TicketDetail ticket) {
    final tp = context.read<TicketProvider>();
    final status = tp.statuses.where((s) => s.id == ticket.status).toList();
    final priority = tp.priorities.where((p) => p.id == ticket.priority).toList();

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(ticket.subject, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (status.isNotEmpty) ColorChip(label: status.first.name, hexColor: status.first.color),
                  if (priority.isNotEmpty) ColorChip(label: priority.first.name, hexColor: priority.first.color),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Raised by ${ticket.raisedByName.isEmpty ? ticket.raisedByEmail : ticket.raisedByName} · '
                '${timeago.format(ticket.createdAt)}',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
              ),
              Text(
                'Assigned to ${ticket.assignedToName}',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
              ),
              const Divider(height: 28),
              Text(ticket.description),
              const SizedBox(height: 24),
              Text('Conversation', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              if (ticket.comments.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text('No replies yet.', style: TextStyle(color: Colors.grey.shade500)),
                ),
              for (final comment in ticket.comments) _CommentBubble(comment: comment),
            ],
          ),
        ),
        _ReplyBar(
          controller: _replyController,
          sending: _sending,
          onSend: _sendReply,
        ),
      ],
    );
  }
}

class _CommentBubble extends StatelessWidget {
  final TicketComment comment;
  const _CommentBubble({required this.comment});

  @override
  Widget build(BuildContext context) {
    final isNote = !comment.isCustomerReply;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isNote ? const Color(0xFFFFF7E6) : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isNote ? const Color(0xFFFCE3A0) : Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(comment.authorName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              const SizedBox(width: 6),
              if (isNote)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFCE3A0),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text('internal note', style: TextStyle(fontSize: 10)),
                ),
              const Spacer(),
              Text(timeago.format(comment.createdAt), style: TextStyle(color: Colors.grey.shade500, fontSize: 11)),
            ],
          ),
          const SizedBox(height: 6),
          Text(comment.content),
        ],
      ),
    );
  }
}

class _ReplyBar extends StatelessWidget {
  final TextEditingController controller;
  final bool sending;
  final VoidCallback onSend;

  const _ReplyBar({required this.controller, required this.sending, required this.onSend});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Colors.grey.shade200)),
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                minLines: 1,
                maxLines: 4,
                decoration: const InputDecoration(hintText: 'Write a reply...'),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              onPressed: sending ? null : onSend,
              icon: sending
                  ? const SizedBox(
                      height: 16,
                      width: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.send),
            ),
          ],
        ),
      ),
    );
  }
}
