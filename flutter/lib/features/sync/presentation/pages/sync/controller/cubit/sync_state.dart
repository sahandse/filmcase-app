import 'package:equatable/equatable.dart';

/// وضعیت صفحه همگام‌سازی.
class SyncState extends Equatable {
  const SyncState({
    this.busy = false,
    this.localCount = 0,
    this.remoteCount,
    this.progressCount,
    this.message,
  });

  final bool busy;
  final int localCount;
  final int? remoteCount;
  final int? progressCount;
  final String? message;

  SyncState copyWith({
    bool? busy,
    int? localCount,
    int? remoteCount,
    int? progressCount,
    String? message,
    bool clearMessage = false,
  }) {
    return SyncState(
      busy: busy ?? this.busy,
      localCount: localCount ?? this.localCount,
      remoteCount: remoteCount ?? this.remoteCount,
      progressCount: progressCount ?? this.progressCount,
      message: clearMessage ? null : (message ?? this.message),
    );
  }

  @override
  List<Object?> get props => [busy, localCount, remoteCount, progressCount, message];
}
