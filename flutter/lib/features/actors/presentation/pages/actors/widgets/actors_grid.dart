import 'package:filmcase/features/actors/domain/entities/actor.dart';
import 'package:flutter/material.dart';

import 'actor_card.dart';

/// شبکه کارت‌های بازیگران.
class ActorsGrid extends StatelessWidget {
  const ActorsGrid({
    super.key,
    required this.actors,
    required this.followed,
    required this.onOpen,
    required this.onToggleFollow,
  });

  final List<Actor> actors;
  final Set<String> followed;
  final ValueChanged<Actor> onOpen;
  final ValueChanged<String> onToggleFollow;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.78,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: actors.length,
      itemBuilder: (context, i) {
        final actor = actors[i];
        return ActorCard(
          actor: actor,
          followed: followed.contains(actor.name),
          onOpen: () => onOpen(actor),
          onToggleFollow: () => onToggleFollow(actor.name),
        );
      },
    );
  }
}
