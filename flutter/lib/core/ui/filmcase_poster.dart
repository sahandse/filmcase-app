import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../models/filmcase_models.dart';
import '../theme/app_theme.dart';
import 'filmcase_press.dart';
import 'persian_date.dart';
import 'poster_badges.dart';

/// کارت پوستر با سایه نرم، برچسب‌های واقعی، عنوان و سال.
class FilmcasePosterCard extends StatelessWidget {
  const FilmcasePosterCard({
    super.key,
    required this.title,
    this.onTap,
    this.onLongPress,
    this.radius = FilmcaseDesign.artworkRadius,
    this.showSubtitle = true,
    this.compact = false,
  });

  final MediaTitle title;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double radius;
  final bool showSubtitle;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final year = persianYearLabel(title.year);
    final genres = title.genres.take(2).map((g) => g.name.trim()).where((g) => g.isNotEmpty).join(' · ');
    final overview = title.overview?.trim() ?? '';
    final subtitle = genres.isNotEmpty ? genres : overview;
    final canOpen = title.slug != null && title.slug!.isNotEmpty;

    Widget content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              boxShadow: filmcaseArtworkShadow,
              color: AppColors.surface,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(radius),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CachedNetworkImage(
                    imageUrl: title.posterUrl ?? '',
                    memCacheWidth: compact ? 240 : 420,
                    maxWidthDiskCache: 720,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => const ColoredBox(color: AppColors.surface),
                    errorWidget: (_, __, ___) => const FilmcasePosterFallback(),
                  ),
                  PosterBadges(title: title, compact: compact),
                ],
              ),
            ),
          ),
        ),
        SizedBox(height: compact ? 5 : 7),
        Row(
          children: [
            Expanded(
              child: Text(
                title.displayTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: compact ? 12 : 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurface,
                  height: 1.45,
                ),
              ),
            ),
            if (year.isNotEmpty || title.year != null) ...[
              const SizedBox(width: 6),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (year.isNotEmpty)
                    Text(
                      year,
                      style: TextStyle(
                        fontSize: compact ? 11 : 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.muted,
                        height: 1.3,
                      ),
                    ),
                  if (title.year != null)
                    Text(
                      title.year.toString(),
                      style: TextStyle(
                        fontSize: compact ? 8.5 : 9.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.muted.withValues(alpha: .8),
                        height: 1.25,
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
        if (showSubtitle)
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: compact ? 10 : 11,
              color: AppColors.muted,
              height: 1.5,
            ),
          ),
      ],
    );

    if (onTap != null || onLongPress != null) {
      content = FilmcasePress(
        enabled: canOpen,
        child: InkWell(
          onTap: canOpen ? onTap : null,
          onLongPress: canOpen ? onLongPress : null,
          borderRadius: BorderRadius.circular(radius),
          child: content,
        ),
      );
    }
    return content;
  }
}
