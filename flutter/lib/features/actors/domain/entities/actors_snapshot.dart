import 'package:equatable/equatable.dart';

import 'actor.dart';

/// فهرست بازیگران همراه با مجموعه نام‌های فالوشده.
class ActorsSnapshot extends Equatable {
  const ActorsSnapshot({this.actors = const [], this.followed = const {}});

  final List<Actor> actors;
  final Set<String> followed;

  @override
  List<Object?> get props => [actors, followed];
}
