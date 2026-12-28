import 'package:equatable/equatable.dart';
import 'package:filmcase/features/actors/domain/entities/actor.dart';

/// وضعیت صفحه فهرست بازیگران.
class ActorsState extends Equatable {
  const ActorsState({
    this.actors = const [],
    this.followed = const {},
    this.query = '',
    this.loading = true,
    this.failed = false,
  });

  final List<Actor> actors;
  final Set<String> followed;
  final String query;
  final bool loading;
  final bool failed;

  List<Actor> get visible {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return actors;
    return actors.where((a) => a.name.toLowerCase().contains(q)).toList();
  }

  ActorsState copyWith({
    List<Actor>? actors,
    Set<String>? followed,
    String? query,
    bool? loading,
    bool? failed,
  }) {
    return ActorsState(
      actors: actors ?? this.actors,
      followed: followed ?? this.followed,
      query: query ?? this.query,
      loading: loading ?? this.loading,
      failed: failed ?? this.failed,
    );
  }

  @override
  List<Object?> get props => [actors, followed, query, loading, failed];
}
