import 'package:filmcase/core/theme/app_theme.dart';
import 'package:filmcase/features/support/domain/entities/ticket_message.dart';
import 'package:flutter/material.dart';

/// حباب نمایش یک پیام در گفت‌وگوی تیکت.
class TicketMessageBubble extends StatelessWidget {
  const TicketMessageBubble({super.key, required this.message});

  final TicketMessage message;

  @override
  Widget build(BuildContext context) {
    final admin = message.isAdmin;
    return Align(
      alignment: admin ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .8),
        decoration: BoxDecoration(
          color: admin ? AppColors.surface : AppColors.softPrimary,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
            admin ? 'پشتیبانی فیلم کیس' : 'شما',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: admin ? AppColors.primary : AppColors.muted,
            ),
          ),
          const SizedBox(height: 4),
          Text(message.body, style: const TextStyle(height: 1.8)),
          const SizedBox(height: 4),
          Text(message.formattedDate, style: const TextStyle(fontSize: 10, color: AppColors.muted)),
        ]),
      ),
    );
  }
}
