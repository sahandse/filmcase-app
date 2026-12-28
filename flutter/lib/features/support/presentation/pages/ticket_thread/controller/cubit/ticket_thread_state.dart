import 'package:equatable/equatable.dart';
import 'package:filmcase/features/support/domain/entities/support_ticket_thread.dart';

/// وضعیت صفحه گفت‌وگوی یک تیکت.
class TicketThreadState extends Equatable {
  const TicketThreadState({
    this.loading = true,
    this.sending = false,
    this.error,
    this.ticket,
  });

  final bool loading;
  final bool sending;
  final String? error;
  final SupportTicketThread? ticket;

  TicketThreadState copyWith({
    bool? loading,
    bool? sending,
    String? error,
    bool clearError = false,
    SupportTicketThread? ticket,
  }) {
    return TicketThreadState(
      loading: loading ?? this.loading,
      sending: sending ?? this.sending,
      error: clearError ? null : (error ?? this.error),
      ticket: ticket ?? this.ticket,
    );
  }

  @override
  List<Object?> get props => [loading, sending, error, ticket];
}
