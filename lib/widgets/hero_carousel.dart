import 'package:flutter/material.dart';
import '../models/title_item.dart';
import '../theme/app_theme.dart';
import '../utils/persian_utils.dart';
import 'badge_pill.dart';

class HeroCarousel extends StatefulWidget {
  final List<TitleItem> items;
  final List<String?> backgrounds;
  final Function(TitleItem) onWatchTap;
  final Function(TitleItem) onDetailTap;
  final Function(TitleItem) onBookmarkTap;

  const HeroCarousel({
    super.key,
    required this.items,
    this.backgrounds = const [],
    required this.onWatchTap,
    required this.onDetailTap,
    required this.onBookmarkTap,
  });

  @override
  State<HeroCarousel> createState() => _HeroCarouselState();
}

class _HeroCarouselState extends State<HeroCarousel> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return const SizedBox.shrink();

    final width = MediaQuery.sizeOf(context).width;
    final height = width >= 900 ? width * 0.40 : width * 1.15;

    return SizedBox(
      height: height.clamp(340.0, 480.0),
      child: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            itemCount: widget.items.length.clamp(0, 5),
            onPageChanged: (idx) => setState(() => _currentPage = idx),
            itemBuilder: (context, index) {
              final item = widget.items[index];
              return _buildHeroSlide(item, index);
            },
          ),

          // Bottom Indicators
          Positioned(
            bottom: 12,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                widget.items.length.clamp(0, 5),
                (index) => Container(
                  width: _currentPage == index ? 20 : 6,
                  height: 6,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    color: _currentPage == index ? AppTheme.primary : Colors.white.withValues(alpha: 0.3),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroSlide(TitleItem item, int index) {
    final image = index < widget.backgrounds.length ? widget.backgrounds[index] ?? item.backdrop ?? item.poster : item.backdrop ?? item.poster;
    return InkWell(
      onTap: () => widget.onDetailTap(item),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Background Image
          if (image != null)
            Image.network(
              image,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(color: AppTheme.surface),
            ),

          // Multi-layer Gradient Overlay (Filimo Cinematic Look)
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.4),
                  Colors.transparent,
                  AppTheme.background.withValues(alpha: 0.8),
                  AppTheme.background,
                ],
                stops: const [0.0, 0.25, 0.75, 1.0],
              ),
            ),
          ),

          // Slide Content Info
          Positioned(
            bottom: 30,
            left: 16,
            right: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Badges row
                Row(
                  children: [
                    if (item.rating > 0) BadgePill.rating(item.rating),
                    const SizedBox(width: 8),
                    if (item.isSeries)
                      BadgePill.series()
                    else if (item.hasDubbed)
                      BadgePill.dubbed()
                    else if (item.hasSubtitled)
                      BadgePill.subtitled(),
                    if (item.year.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      BadgePill(text: PersianUtils.toPersianDigits(item.year)),
                    ],
                  ],
                ),
                const SizedBox(height: 10),

                // Main Title
                Text(
                  item.displayName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    fontFamily: AppTheme.fontFamily,
                  ),
                ),
                if (item.plotFa != null && item.plotFa!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    item.plotFa!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12,
                      fontFamily: AppTheme.fontFamily,
                    ),
                  ),
                ],
                const SizedBox(height: 14),

                // Action Buttons
                Row(
                  children: [
                    // Play / Watch Button (Primary Amber)
                    Expanded(
                      flex: 3,
                      child: ElevatedButton.icon(
                        onPressed: () => widget.onWatchTap(item),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primary,
                          foregroundColor: Colors.black,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.play_arrow_rounded, size: 24),
                        label: const Text(
                          'پخش آنلاین',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            fontFamily: AppTheme.fontFamily,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),

                    // Bookmark / List Button (Glass)
                    ElevatedButton.icon(
                      onPressed: () => widget.onBookmarkTap(item),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: 0.12),
                        foregroundColor: AppTheme.textPrimary,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.bookmark_border_rounded, size: 20),
                      label: const Text(
                        'لیست من',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          fontFamily: AppTheme.fontFamily,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
