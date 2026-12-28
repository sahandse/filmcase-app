import 'package:equatable/equatable.dart';

/// خلاصه یک تیکت پشتیبانی در فهرست تیکت‌ها.
class SupportTicketSummary extends Equatable {
  const SupportTicketSummary({
    required this.id,
    required this.subject,
    required this.categoryLabel,
    required this.statusLabel,
  });

  factory SupportTicketSummary.fromJson(Map<String, dynamic> json) {
    return SupportTicketSummary(
      id: (json['id'] as num?)?.toInt() ?? 0,
      subject: (json['subject'] ?? '').toString(),
      categoryLabel: (json['category_label'] ?? '').toString(),
      statusLabel: (json['status_label'] ?? '').toString(),
    );
  }

  final int id;
  final String subject;
  final String categoryLabel;
  final String statusLabel;

  @override
  List<Object?> get props => [id, subject, categoryLabel, statusLabel];
}
