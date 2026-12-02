import 'package:flutter/material.dart';
import '../models/title_item.dart';
import '../theme/app_theme.dart';
import '../utils/persian_utils.dart';
import 'badge_pill.dart';

class MovieCard extends StatelessWidget {
  final TitleItem item;
  final VoidCallback onTap;
  final double width;

  const MovieCard({
    super.key,
    required this.item,
    required this.onTap,
    this.width = 125,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
    final effectiveWidth = width.isFinite ? width : constraints.maxWidth;
    final scaler = MediaQuery.textScalerOf(context);
    final footer = scaler.scale(13) * 1.5 + scaler.scale(11) * 1.5 + 12;
    final height = (effectiveWidth * 1.5).clamp(0.0, constraints.hasBoundedHeight
      ? (constraints.maxHeight - footer).clamp(0.0, double.infinity) : double.infinity).toDouble();

    return SizedBox(
      width: effectiveWidth,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        focusColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Poster Box
            Container(
              height: height,
              width: effectiveWidth,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.35),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (item.poster != null && item.poster!.isNotEmpty)
                      Image.network(
                        item.poster!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _buildFallbackPoster(context),
                        loadingBuilder: (_, child, progress) {
                          if (progress == null) return child;
                          return Container(
                            color: Theme.of(context).colorScheme.surfaceContainerHighest,
                            child: Center(
                              child: SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Theme.of(context).colorScheme.primary),
                              ),
                            ),
                          );
                        },
                      )
                    else
                      _buildFallbackPoster(context),

                    // Gradient overlays (Filimo style)
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.black.withValues(alpha: 0.1),
                              Colors.black.withValues(alpha: 0.85),
                            ],
                            stops: const [0.4, 0.7, 1.0],
                          ),
                        ),
                      ),
                    ),

                    // Top Rating Badge
                    if (item.rating > 0)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: BadgePill.rating(item.rating),
                      ),

                    // Bottom badges (dubbed or series)
                    Positioned(
                      bottom: 8,
                      right: 8,
                      child: Row(
                        children: [
                          if (item.isSeries)
                            BadgePill.series()
                          else if (item.hasDubbed)
                            BadgePill.dubbed()
                          else if (item.hasSubtitled)
                            BadgePill.subtitled(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),

            // Title
            Text(
              item.displayName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                fontFamily: AppTheme.fontFamily,
              ),
            ),
            const SizedBox(height: 2),

            // Subtitle meta (year & genre)
            Row(
              children: [
                if (item.year.isNotEmpty) ...[
                  Text(
                    PersianUtils.toPersianDigits(item.year),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 11,
                      fontFamily: AppTheme.fontFamily,
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                if (item.genre != null && item.genre!.isNotEmpty)
                  Expanded(
                    child: Text(
                      item.genre!.split(',').first.trim(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 11,
                        fontFamily: AppTheme.fontFamily,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
    });
  }

  Widget _buildFallbackPoster(BuildContext context) {
    return Container(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Center(
        child: Icon(
          item.isSeries ? Icons.tv_rounded : Icons.movie_rounded,
          size: 40,
          color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
        ),
      ),
    );
  }
}
