import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/ticket_provider.dart';
import '../services/api_client.dart';

class CreateTicketScreen extends StatefulWidget {
  const CreateTicketScreen({super.key});

  @override
  State<CreateTicketScreen> createState() => _CreateTicketScreenState();
}

class _CreateTicketScreenState extends State<CreateTicketScreen> {
  final _formKey = GlobalKey<FormState>();
  final _subjectController = TextEditingController();
  final _descriptionController = TextEditingController();
  int? _selectedType;
  int? _selectedTeam;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _subjectController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    final tp = context.read<TicketProvider>();
    final auth = context.read<AuthProvider>();
    try {
      await tp.createTicket(
        subject: _subjectController.text.trim(),
        description: _descriptionController.text.trim(),
        ticketType: _selectedType,
        team: _selectedTeam,
        raisedByName: auth.currentUser?.fullName ?? '',
        raisedByEmail: auth.currentUser?.email ?? '',
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      setState(() {
        _error = e is ApiException ? e.message : 'Could not create the ticket.';
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tp = context.watch<TicketProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('New ticket')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _subjectController,
                  decoration: const InputDecoration(labelText: 'Subject'),
                  validator: (v) => (v == null || v.isEmpty) ? 'Please add a subject' : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _descriptionController,
                  decoration: const InputDecoration(labelText: 'Describe the issue'),
                  maxLines: 6,
                  validator: (v) => (v == null || v.isEmpty) ? 'Please describe the issue' : null,
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<int>(
                  value: _selectedType,
                  decoration: const InputDecoration(labelText: 'Type (optional)'),
                  items: tp.types
                      .map((t) => DropdownMenuItem(value: t.id, child: Text(t.name)))
                      .toList(),
                  onChanged: (v) => setState(() => _selectedType = v),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<int>(
                  value: _selectedTeam,
                  decoration: const InputDecoration(labelText: 'Team (optional)'),
                  items: tp.teams
                      .map((t) => DropdownMenuItem(value: t.id, child: Text(t.name)))
                      .toList(),
                  onChanged: (v) => setState(() => _selectedTeam = v),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 14),
                  Text(_error!, style: const TextStyle(color: Colors.red)),
                ],
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _submitting ? null : _submit,
                  child: _submitting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Submit ticket'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
