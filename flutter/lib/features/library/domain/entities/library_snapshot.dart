import 'package:equatable/equatable.dart';
import 'package:filmcase/features/history/domain/entities/watch_history_entry.dart';

/// محتوای کتابخانه شخصی: ردیف‌های تاریخچه و تعداد لیست علاقه‌مندی.
class LibrarySnapshot extends Equatable {
  const LibrarySnapshot({this.entries = const [], this.savedCount = 0});

  final List<WatchHistoryEntry> entries;
  final int savedCount;

  @override
  List<Object?> get props => [entries, savedCount];
}
