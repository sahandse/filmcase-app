import 'package:equatable/equatable.dart';

/// نتیجه یک عملیات همگام‌سازی.
class SyncResult extends Equatable {
  const SyncResult({required this.remoteCount, required this.message});

  final int remoteCount;
  final String message;

  @override
  List<Object?> get props => [remoteCount, message];
}
