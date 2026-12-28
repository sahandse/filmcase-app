import 'package:equatable/equatable.dart';

/// یک پیام در گفت‌وگوی تیکت پشتیبانی.
class TicketMessage extends Equatable {
  const TicketMessage({required this.body, required this.isAdmin, required this.createdAt});

  factory TicketMessage.fromJson(Map<String, dynamic> json) {
    return TicketMessage(
      body: (json['body'] ?? '').toString(),
      isAdmin: json['is_admin'] == true,
      createdAt: json['created_at']?.toString(),
    );
  }

  final String body;
  final bool isAdmin;
  final String? createdAt;

  String get formattedDate {
    final date = DateTime.tryParse(createdAt ?? '')?.toLocal();
    if (date == null) return '';
    String two(int v) => v.toString().padLeft(2, '0');
    return '${date.year}/${two(date.month)}/${two(date.day)} ${two(date.hour)}:${two(date.minute)}';
  }

  @override
  List<Object?> get props => [body, isAdmin, createdAt];
}
