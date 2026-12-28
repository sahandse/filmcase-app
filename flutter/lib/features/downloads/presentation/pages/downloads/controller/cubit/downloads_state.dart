import 'package:equatable/equatable.dart';

import 'package:filmcase/core/models/download_models.dart';
import 'package:filmcase/features/downloads/download_repository.dart';

enum DownloadListFilter { all, active, completed, failed }

class DownloadsState extends Equatable {
  const DownloadsState({
    this.entries = const <DownloadEntry>[],
    this.filter = DownloadListFilter.all,
    this.query = '',
    this.loading = true,
  });

  final List<DownloadEntry> entries;
  final DownloadListFilter filter;
  final String query;
  final bool loading;

  DownloadsState copyWith({
    List<DownloadEntry>? entries,
    DownloadListFilter? filter,
    String? query,
    bool? loading,
  }) {
    return DownloadsState(
      entries: entries ?? this.entries,
      filter: filter ?? this.filter,
      query: query ?? this.query,
      loading: loading ?? this.loading,
    );
  }

  @override
  List<Object?> get props => [entries, filter, query, loading];
}
