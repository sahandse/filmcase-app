import 'package:flutter/material.dart';
import '../models/title_item.dart';
import '../theme/app_theme.dart';
import '../utils/persian_utils.dart';
import 'badge_pill.dart';

class Top10Card extends StatelessWidget {
  final TitleItem item;
  final int rank; // 1 to 10
  final VoidCallback onTap;

  const Top10Card({
    super.key,
    required this.item,
    required this.rank,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const cardWidth = 125.0;
    const cardHeight = 187.5; // 2:3 ratio

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(left: 12),
        width: cardWidth + 38,
        height: cardHeight + 46,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Big Stylized Outline Rank Number (Filimo Identity)
            Positioned(
              right: 0,
              bottom: 40,
              child: Text(
                PersianUtils.toPersianDigits(rank),
                style: TextStyle(
                  fontSize: 88,
                  fontWeight: FontWeight.w900,
                  fontFamily: AppTheme.fontFamily,
                  foreground: Paint()
                    ..style = PaintingStyle.stroke
                    ..strokeWidth = 2.5
                    ..color = Theme.of(context).colorScheme.primary.withValues(alpha: 0.5),
                ),
              ),
            ),

            // Card offset so number peeks from behind
            Positioned(
              left: 0,
              top: 0,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: cardWidth,
                    height: cardHeight,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      color: Theme.of(context).colorScheme.surfaceContainerHighest,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.4),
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
                              errorBuilder: (_, __, ___) => Container(color: Theme.of(context).colorScheme.surfaceContainerHighest),
                            ),
                          // Dark gradient overlay
                          Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  Colors.black.withValues(alpha: 0.8),
                                ],
                                stops: const [0.5, 1.0],
                              ),
                            ),
                          ),
                          if (item.rating > 0)
                            Positioned(
                              top: 8,
                              right: 8,
                              child: BadgePill.rating(item.rating),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: cardWidth,
                    child: Text(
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
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
