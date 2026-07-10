import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/ticket_provider.dart';
import '../widgets/ticket_card.dart';
import 'create_ticket_screen.dart';
import 'ticket_detail_screen.dart';

class TicketListScreen extends StatefulWidget {
  const TicketListScreen({super.key});

  @override
  State<TicketListScreen> createState() => _TicketListScreenState();
}

class _TicketListScreenState extends State<TicketListScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final tp = context.read<TicketProvider>();
      tp.loadLookups();
      tp.loadTickets();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tp = context.watch<TicketProvider>();
    final auth = context.watch<AuthProvider>();
    final isAgent = auth.currentUser?.isAgent ?? false;

    return Scaffold(
      appBar: AppBar(
        title: Text(isAgent ? 'All Tickets' : 'My Tickets'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final created = await Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const CreateTicketScreen()),
          );
          if (created == true) tp.loadTickets();
        },
        icon: const Icon(Icons.add),
        label: const Text('New ticket'),
      ),
      body: RefreshIndicator(
        onRefresh: tp.loadTickets,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search tickets...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            tp.setSearch('');
                          },
                        )
                      : null,
                ),
                onSubmitted: tp.setSearch,
              ),
            ),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _FilterChipButton(
                    label: 'All statuses',
                    selected: tp.filterStatus == null,
                    onTap: () => tp.setStatusFilter(null),
                  ),
                  for (final s in tp.statuses)
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: _FilterChipButton(
                        label: s.name,
                        selected: tp.filterStatus == s.id,
                        onTap: () => tp.setStatusFilter(s.id),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _buildBody(tp),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(TicketProvider tp) {
    if (tp.isLoading && tp.tickets.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (tp.errorMessage != null && tp.tickets.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.wifi_off, size: 40, color: Colors.grey.shade400),
              const SizedBox(height: 12),
              Text(tp.errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: tp.loadTickets, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }
    if (tp.tickets.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.inbox_outlined, size: 48, color: Colors.grey.shade400),
            const SizedBox(height: 12),
            const Text('No tickets found'),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
      itemCount: tp.tickets.length,
      itemBuilder: (context, i) {
        final ticket = tp.tickets[i];
        return TicketCard(
          ticket: ticket,
          onTap: () async {
            await Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => TicketDetailScreen(ticketId: ticket.id)),
            );
            tp.loadTickets();
          },
        );
      },
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChipButton({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: Theme.of(context).colorScheme.primary.withOpacity(0.15),
      labelStyle: TextStyle(
        color: selected ? Theme.of(context).colorScheme.primary : Colors.black87,
        fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
      ),
      backgroundColor: Colors.white,
      side: BorderSide(color: Colors.grey.shade300),
    );
  }
}
