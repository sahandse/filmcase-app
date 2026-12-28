import 'package:equatable/equatable.dart';

/// وضعیت صفحه کنترل والدین.
class FamilyState extends Equatable {
  const FamilyState({
    this.active = false,
    this.pin = '',
    this.confirm = '',
    this.field = 0,
    this.busy = false,
    this.error,
  });

  final bool active;
  final String pin;
  final String confirm;
  final int field;
  final bool busy;
  final String? error;

  FamilyState copyWith({
    bool? active,
    String? pin,
    String? confirm,
    int? field,
    bool? busy,
    String? error,
    bool clearError = false,
  }) {
    return FamilyState(
      active: active ?? this.active,
      pin: pin ?? this.pin,
      confirm: confirm ?? this.confirm,
      field: field ?? this.field,
      busy: busy ?? this.busy,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [active, pin, confirm, field, busy, error];
}
