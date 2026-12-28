import 'package:equatable/equatable.dart';

import 'ticket_message.dart';

/// جزئیات کامل یک تیکت پشتیبانی همراه با پیام‌ها.
class SupportTicketThread extends Equatable {
  const SupportTicketThread({
    required this.id,
    required this.subject,
    required this.categoryLabel,
    required this.statusLabel,
    required this.status,
    required this.messages,
  });

  factory SupportTicketThread.fromJson(Map<String, dynamic> json) {
    final rawMessages = json['messages'] is List ? json['messages'] as List : const [];
    return SupportTicketThread(
      id: (json['id'] as num?)?.toInt() ?? 0,
      subject: (json['subject'] ?? '').toString(),
      categoryLabel: (json['category_label'] ?? '').toString(),
      statusLabel: (json['status_label'] ?? '').toString(),
      status: (json['status'] ?? '').toString(),
      messages: rawMessages
          .whereType<Map>()
          .map((e) => TicketMessage.fromJson(Map<String, dynamic>.from(e)))
          .toList(growable: false),
    );
  }

  final int id;
  final String subject;
  final String categoryLabel;
  final String statusLabel;
  final String status;
  final List<TicketMessage> messages;

  bool get isClosed => status == 'closed';

  @override
  List<Object?> get props => [id, subject, categoryLabel, statusLabel, status, messages];
}
