import 'package:equatable/equatable.dart';
import 'package:filmcase/features/history/domain/entities/watch_history_entry.dart';

/// وضعیت صفحه تاریخچه تماشا.
class HistoryState extends Equatable {
  const HistoryState({
    this.entries = const [],
    this.unfinished = false,
    this.loading = true,
  });

  final List<WatchHistoryEntry> entries;
  final bool unfinished;
  final bool loading;

  List<WatchHistoryEntry> get visibleEntries => unfinished
      ? entries.where((entry) => !entry.completed).toList()
      : entries;

  HistoryState copyWith({
    List<WatchHistoryEntry>? entries,
    bool? unfinished,
    bool? loading,
  }) {
    return HistoryState(
      entries: entries ?? this.entries,
      unfinished: unfinished ?? this.unfinished,
      loading: loading ?? this.loading,
    );
  }

  @override
  List<Object?> get props => [entries, unfinished, loading];
}
