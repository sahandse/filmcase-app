import 'package:cached_network_image/cached_network_image.dart';
import 'package:filmcase/core/family/family_mode.dart';
import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:filmcase/core/ui/filmcase_ui.dart';
import 'package:filmcase/core/ui/poster_badges.dart';
import 'package:filmcase/features/tv/tv_catalog.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// شبکه پوسترهای آرشیو ژانر.
class GenreArchiveGrid extends StatelessWidget {
  const GenreArchiveGrid({super.key, required this.rows});

  final List<MediaTitle> rows;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: FilmcaseLayout.posterColumns(MediaQuery.sizeOf(context).width),
        childAspectRatio: .59,
        crossAxisSpacing: 10,
        mainAxisSpacing: 12,
      ),
      itemCount: rows.length,
      itemBuilder: (context, index) {
        final title = rows[index];
        void open() {
          if (FamilyMode.allows(title) && title.slug != null) {
            context.push('/detail/${Uri.encodeComponent(title.slug!)}');
          }
        }

        final child = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CachedNetworkImage(
                      imageUrl: title.posterUrl ?? '',
                      fit: BoxFit.cover,
                      memCacheWidth: 480,
                      errorWidget: (_, __, ___) => const Icon(Icons.movie),
                    ),
                    PosterBadges(title: title),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(title.displayTitle, maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        );
        return TvDevice.active
            ? TvFocusTile(onPressed: open, child: child)
            : InkWell(onTap: open, child: child);
      },
    );
  }
}
