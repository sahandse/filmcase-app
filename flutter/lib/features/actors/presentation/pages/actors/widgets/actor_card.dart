import 'package:cached_network_image/cached_network_image.dart';
import 'package:filmcase/core/theme/app_theme.dart';
import 'package:filmcase/features/actors/domain/entities/actor.dart';
import 'package:flutter/material.dart';

/// کارت یک بازیگر در فهرست بازیگران.
class ActorCard extends StatelessWidget {
  const ActorCard({
    super.key,
    required this.actor,
    required this.followed,
    required this.onOpen,
    required this.onToggleFollow,
  });

  final Actor actor;
  final bool followed;
  final VoidCallback onOpen;
  final VoidCallback onToggleFollow;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(
            child: actor.photoUrl.isNotEmpty
                ? CachedNetworkImage(
                    imageUrl: actor.photoUrl,
                    fit: BoxFit.cover,
                    errorWidget: (_, __, ___) => const ColoredBox(
                      color: AppColors.surface,
                      child: Icon(Icons.person_outline, size: 48),
                    ),
                  )
                : const ColoredBox(
                    color: AppColors.surface,
                    child: Icon(Icons.person_outline, size: 48),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
            child: Text(
              actor.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          if (actor.bio.trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 4),
              child: Text(
                actor.bio,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.muted, fontSize: 11, height: 1.4),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
            child: Row(children: [
              Text(
                '${actor.titleCount} عنوان',
                style: const TextStyle(color: AppColors.muted, fontSize: 11),
              ),
              const Spacer(),
              IconButton(
                tooltip: followed ? 'لغو فالو' : 'فالو',
                iconSize: 20,
                onPressed: onToggleFollow,
                icon: Icon(
                  followed ? Icons.favorite : Icons.favorite_border,
                  color: followed ? AppColors.primary : AppColors.muted,
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
