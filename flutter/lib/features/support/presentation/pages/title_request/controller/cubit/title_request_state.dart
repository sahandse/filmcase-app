import 'package:equatable/equatable.dart';

/// وضعیت فرم درخواست افزودن فیلم یا سریال.
class TitleRequestState extends Equatable {
  const TitleRequestState({
    this.type = 'movie',
    this.busy = false,
    this.done = false,
    this.error,
  });

  final String type;
  final bool busy;
  final bool done;
  final String? error;

  TitleRequestState copyWith({
    String? type,
    bool? busy,
    bool? done,
    String? error,
    bool clearError = false,
  }) {
    return TitleRequestState(
      type: type ?? this.type,
      busy: busy ?? this.busy,
      done: done ?? this.done,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [type, busy, done, error];
}
