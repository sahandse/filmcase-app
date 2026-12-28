import 'package:equatable/equatable.dart';

/// وضعیت فرم ثبت تیکت جدید.
class NewTicketState extends Equatable {
  const NewTicketState({
    this.loggedIn = false,
    this.category = 'general',
    this.busy = false,
    this.error,
  });

  final bool loggedIn;
  final String category;
  final bool busy;
  final String? error;

  NewTicketState copyWith({
    bool? loggedIn,
    String? category,
    bool? busy,
    String? error,
    bool clearError = false,
  }) {
    return NewTicketState(
      loggedIn: loggedIn ?? this.loggedIn,
      category: category ?? this.category,
      busy: busy ?? this.busy,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [loggedIn, category, busy, error];
}
