import 'package:equatable/equatable.dart';

/// یک ردیف تاریخچه تماشا.
class WatchHistoryEntry extends Equatable {
  const WatchHistoryEntry({
    required this.key,
    required this.slug,
    required this.title,
    required this.poster,
    required this.progress,
    required this.completed,
  });

  final String key;
  final String slug;
  final String title;
  final String poster;
  final double progress;
  final bool completed;

  @override
  List<Object?> get props => [key, slug, title, poster, progress, completed];
}
