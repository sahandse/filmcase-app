import 'package:equatable/equatable.dart';
import 'package:filmcase/features/support/domain/entities/support_ticket_summary.dart';

/// وضعیت صفحه فهرست تیکت‌های پشتیبانی.
class SupportState extends Equatable {
  const SupportState({
    this.loading = true,
    this.loggedIn = false,
    this.error,
    this.tickets = const [],
  });

  final bool loading;
  final bool loggedIn;
  final String? error;
  final List<SupportTicketSummary> tickets;

  SupportState copyWith({
    bool? loading,
    bool? loggedIn,
    String? error,
    bool clearError = false,
    List<SupportTicketSummary>? tickets,
  }) {
    return SupportState(
      loading: loading ?? this.loading,
      loggedIn: loggedIn ?? this.loggedIn,
      error: clearError ? null : (error ?? this.error),
      tickets: tickets ?? this.tickets,
    );
  }

  @override
  List<Object?> get props => [loading, loggedIn, error, tickets];
}
