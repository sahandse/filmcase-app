import 'package:filmcase/features/imdb_hub/domain/repository/imdb_hub_repository.dart';

class ImdbHubState {
  const ImdbHubState({
    this.tab = 0,
    this.loading = true,
    this.error,
    this.rows = const <Map<String, dynamic>>[],
    this.cached = false,
    this.updated,
    this.calendarQuery = '',
  });

  final int tab;
  final bool loading;
  final String? error;
  final List<Map<String, dynamic>> rows;
  final bool cached;
  final DateTime? updated;
  final String calendarQuery;

  ImdbHubState copyWith({
    int? tab,
    bool? loading,
    String? error,
    bool clearError = false,
    List<Map<String, dynamic>>? rows,
    bool? cached,
    DateTime? updated,
    bool clearUpdated = false,
    String? calendarQuery,
  }) {
    return ImdbHubState(
      tab: tab ?? this.tab,
      loading: loading ?? this.loading,
      error: clearError ? null : (error ?? this.error),
      rows: rows ?? this.rows,
      cached: cached ?? this.cached,
      updated: clearUpdated ? null : (updated ?? this.updated),
      calendarQuery: calendarQuery ?? this.calendarQuery,
    );
  }
}
