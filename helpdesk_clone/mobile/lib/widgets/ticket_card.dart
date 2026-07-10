import 'package:flutter/material.dart';
import 'package:timeago/timeago.dart' as timeago;

import '../models/ticket.dart';
import 'color_chip.dart';

class TicketCard extends StatelessWidget {
  final TicketSummary ticket;
  final VoidCallback onTap;

  const TicketCard({super.key, required this.ticket, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '#${ticket.id} · ${ticket.subject}',
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ColorChip(label: ticket.statusName, hexColor: ticket.statusColor),
                  ColorChip(label: ticket.priorityName, hexColor: ticket.priorityColor),
                  if (ticket.teamName != null)
                    Chip(
                      label: Text(ticket.teamName!, style: const TextStyle(fontSize: 12)),
                      visualDensity: VisualDensity.compact,
                      backgroundColor: Colors.grey.shade100,
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    ticket.assignedToName ?? 'Unassigned',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                  ),
                  Row(
                    children: [
                      Icon(Icons.chat_bubble_outline, size: 14, color: Colors.grey.shade500),
                      const SizedBox(width: 4),
                      Text('${ticket.commentCount}',
                          style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                      const SizedBox(width: 10),
                      Text(
                        timeago.format(ticket.updatedAt),
                        style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
