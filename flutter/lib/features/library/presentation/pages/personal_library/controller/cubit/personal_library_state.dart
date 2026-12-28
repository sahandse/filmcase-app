import 'package:equatable/equatable.dart';
import 'package:filmcase/features/history/domain/entities/watch_history_entry.dart';

/// وضعیت صفحه کتابخانه شخصی.
class PersonalLibraryState extends Equatable {
  const PersonalLibraryState({
    this.entries = const [],
    this.savedCount = 0,
    this.tab = 0,
    this.loading = true,
  });

  final List<WatchHistoryEntry> entries;
  final int savedCount;
  final int tab;
  final bool loading;

  List<WatchHistoryEntry> get active =>
      entries.where((entry) => !entry.completed).toList();

  List<WatchHistoryEntry> get finished =>
      entries.where((entry) => entry.completed).toList();

  List<WatchHistoryEntry> get rows => tab == 1 ? active : finished;

  PersonalLibraryState copyWith({
    List<WatchHistoryEntry>? entries,
    int? savedCount,
    int? tab,
    bool? loading,
  }) {
    return PersonalLibraryState(
      entries: entries ?? this.entries,
      savedCount: savedCount ?? this.savedCount,
      tab: tab ?? this.tab,
      loading: loading ?? this.loading,
    );
  }

  @override
  List<Object?> get props => [entries, savedCount, tab, loading];
}
