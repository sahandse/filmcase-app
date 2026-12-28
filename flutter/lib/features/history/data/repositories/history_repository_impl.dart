import 'dart:async';

import 'package:filmcase/features/history/watch_history.dart';
import 'package:injectable/injectable.dart';

import '../../domain/entities/watch_history_entry.dart';
import '../../domain/repository/history_repository.dart';
import '../datasources/history_local_datasource.dart';

/// پیاده‌سازی تاریخچه تماشا روی حافظه محلی دستگاه.
@LazySingleton(as: HistoryRepository)
class HistoryRepositoryImpl implements HistoryRepository {
  HistoryRepositoryImpl(this._local) {
    _local.revision.addListener(_onRevision);
  }

  final HistoryLocalDataSource _local;
  final StreamController<void> _controller = StreamController<void>.broadcast();

  void _onRevision() {
    if (!_controller.isClosed) _controller.add(null);
  }

  @override
  Stream<void> get changes => _controller.stream;

  @override
  Future<List<WatchHistoryEntry>> entries() async =>
      _local.readEntries().map(_toEntity).toList();

  @override
  Future<void> remove(String key) => _local.remove(key);

  @override
  Future<void> clear() => _local.clear();

  WatchHistoryEntry _toEntity(Map<String, dynamic> map) => WatchHistoryEntry(
        key: map['key']?.toString() ?? '',
        slug: map['slug']?.toString() ?? '',
        title: map['title']?.toString() ?? '',
        poster: map['poster']?.toString() ?? '',
        progress: WatchHistory.progress(map),
        completed: map['completed'] == true,
      );
}
