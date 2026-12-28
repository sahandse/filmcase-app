import 'dart:async';

import 'package:filmcase/features/history/domain/entities/watch_history_entry.dart';
import 'package:filmcase/features/history/watch_history.dart';
import 'package:injectable/injectable.dart';

import '../../domain/entities/library_snapshot.dart';
import '../../domain/repository/library_repository.dart';
import '../datasources/library_local_datasource.dart';

/// پیاده‌سازی کتابخانه شخصی روی حافظه محلی دستگاه.
@LazySingleton(as: LibraryRepository)
class LibraryRepositoryImpl implements LibraryRepository {
  LibraryRepositoryImpl(this._local) {
    _local.revision.addListener(_onRevision);
  }

  final LibraryLocalDataSource _local;
  final StreamController<void> _controller = StreamController<void>.broadcast();

  void _onRevision() {
    if (!_controller.isClosed) _controller.add(null);
  }

  @override
  Stream<void> get changes => _controller.stream;

  @override
  Future<LibrarySnapshot> load() async {
    final entries = _local.readHistory().map(_toEntity).toList();
    return LibrarySnapshot(entries: entries, savedCount: _local.savedCount());
  }

  WatchHistoryEntry _toEntity(Map<String, dynamic> map) => WatchHistoryEntry(
        key: map['key']?.toString() ?? '',
        slug: map['slug']?.toString() ?? '',
        title: map['title']?.toString() ?? '',
        poster: map['poster']?.toString() ?? '',
        progress: WatchHistory.progress(map),
        completed: map['completed'] == true,
      );
}
