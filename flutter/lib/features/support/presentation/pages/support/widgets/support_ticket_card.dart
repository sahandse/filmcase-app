import 'package:filmcase/core/theme/app_theme.dart';
import 'package:filmcase/features/support/domain/entities/support_ticket_summary.dart';
import 'package:flutter/material.dart';

/// کارت خلاصه یک تیکت پشتیبانی.
class SupportTicketCard extends StatelessWidget {
  const SupportTicketCard({super.key, required this.ticket, required this.onTap});

  final SupportTicketSummary ticket;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.confirmation_number_outlined, color: AppColors.primary),
        title: Text(ticket.subject, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text('${ticket.categoryLabel} • ${ticket.statusLabel}'),
        trailing: const Icon(Icons.chevron_left),
        onTap: onTap,
      ),
    );
  }
}
