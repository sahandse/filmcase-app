import 'package:equatable/equatable.dart';
import 'package:filmcase/core/models/filmcase_models.dart';

/// وضعیت صفحه آرشیو ژانر.
class GenreArchiveState extends Equatable {
  const GenreArchiveState({
    this.items = const {},
    this.visited = const {},
    this.next,
    this.total,
    this.type = '',
    this.loading = true,
    this.failed = false,
  });

  final Map<String, MediaTitle> items;
  final Set<String> visited;
  final String? next;
  final int? total;
  final String type;
  final bool loading;
  final bool failed;

  GenreArchiveState copyWith({
    Map<String, MediaTitle>? items,
    Set<String>? visited,
    String? next,
    bool clearNext = false,
    int? total,
    bool clearTotal = false,
    String? type,
    bool? loading,
    bool? failed,
  }) {
    return GenreArchiveState(
      items: items ?? this.items,
      visited: visited ?? this.visited,
      next: clearNext ? null : (next ?? this.next),
      total: clearTotal ? null : (total ?? this.total),
      type: type ?? this.type,
      loading: loading ?? this.loading,
      failed: failed ?? this.failed,
    );
  }

  @override
  List<Object?> get props => [items, visited, next, total, type, loading, failed];
}
