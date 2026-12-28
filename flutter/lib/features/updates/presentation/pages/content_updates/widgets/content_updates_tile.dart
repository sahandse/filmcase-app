import 'package:cached_network_image/cached_network_image.dart';
import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:filmcase/features/tv/tv_catalog.dart';
import 'package:flutter/material.dart';

/// کارت یک عنوان در فهرست مرکز بروزرسانی.
class ContentUpdatesTile extends StatelessWidget {
  const ContentUpdatesTile({super.key, required this.title, required this.onOpen});

  final MediaTitle title;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final date = title.updatedAt!.toLocal().toString().split('.').first;
    final tile = ListTile(
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: 44,
          height: 64,
          child: CachedNetworkImage(
            imageUrl: title.posterUrl ?? '',
            memCacheWidth: 240,
            fit: BoxFit.cover,
            errorWidget: (_, __, ___) => const Icon(Icons.movie_outlined),
          ),
        ),
      ),
      title: Text(title.displayTitle),
      subtitle: Text('آخرین تغییر: $date'),
      trailing: const Icon(Icons.chevron_left),
      onTap: TvDevice.active ? null : onOpen,
    );
    return Card(
      child: TvDevice.active
          ? TvFocusTile(onPressed: onOpen, child: tile)
          : tile,
    );
  }
}
