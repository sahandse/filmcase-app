import '../../features/history/watch_history.dart';
import '../family/family_mode.dart';
import '../di/injection_container.dart';
import '../theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import '../models/filmcase_models.dart';

/// Overlay for actual catalogue metadata; never fetches or invents values.
///
/// The layout follows the FilmTime style: content type on the left, rating on
/// the right, genre and audio variants along the bottom edge.
class PosterBadges extends StatelessWidget {
  const PosterBadges({super.key, required this.title, this.compact = false, this.bookmarkSpace = false});
  final MediaTitle title;
  final bool compact, bookmarkSpace;

  Widget _badge(String label, Color foreground, {bool dense = false}) => Container(
    padding: EdgeInsets.symmetric(horizontal: dense ? 4 : compact ? 5 : 7, vertical: dense ? 1 : compact ? 2 : 3),
    decoration: BoxDecoration(color: const Color(0xCC111111), borderRadius: BorderRadius.circular(6)),
    child: Text(
      label,
      maxLines: 1,
      softWrap: false,
      style: TextStyle(fontSize: dense ? 9 : compact ? 10 : 11, fontWeight: FontWeight.w800, color: foreground, height: 1.3),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final rating = title.imdbRating ?? title.rating;
    final hasRating = rating != null && rating.isFinite && rating > 0 && rating <= 10;
    final hasTrailer = (title.trailerUrl ?? '').trim().isNotEmpty;
    final hasHd = title.streams.any((s) {
      final q = (s['quality_label'] ?? s['quality'] ?? '').toString().toLowerCase();
      return q.contains('hd') || q.contains('1080') || q.contains('720') || q.contains('4k') || q.contains('uhd');
    });
    final isSeries = title.type == 'series' || title.seasons.isNotEmpty;
    final typeLabel = isSeries ? 'سریال' : (title.type == 'movie' ? 'فیلم' : null);
    final dub = title.hasVariant('dub'), sub = title.hasVariant('sub');
    return IgnorePointer(
      child: LayoutBuilder(builder: (context, box) {
        final narrow = box.maxWidth < 108;
        final dense = box.maxWidth < 170;
        return Stack(children: [
          if (!FamilyMode.enabled.value && title.slug != null && sl.isRegistered<SharedPreferences>())
            Positioned(bottom: 0, left: 0, right: 0, child: ValueListenableBuilder<int>(
              valueListenable: WatchHistory.revision,
              builder: (context, _, __) {
                final progress = WatchHistory.progressForSlug(sl<SharedPreferences>(), title.slug!);
                return progress > 0
                    ? LinearProgressIndicator(
                        value: progress,
                        minHeight: 3,
                        backgroundColor: Colors.black54,
                        valueColor: const AlwaysStoppedAnimation(AppColors.primary),
                      )
                    : const SizedBox.shrink();
              },
            )),
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x66000000), Colors.transparent, Colors.transparent, Color(0xAA000000)],
                  stops: [0, .22, .68, 1],
                ),
              ),
            ),
          ),
          if (typeLabel != null) Positioned(top: 6, left: 6, child: _badge(typeLabel, Colors.white, dense: narrow)),
          if (hasRating) Positioned(top: 6, right: 6, child: _badge('★ ${rating.toStringAsFixed(1)}', AppColors.primary, dense: narrow)),
          Positioned(
            left: 6,
            right: 6,
            bottom: 7,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (hasHd || hasTrailer) Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Wrap(
                    alignment: WrapAlignment.start,
                    spacing: 3,
                    runSpacing: 2,
                    children: [
                      if (hasHd) _badge('HD', const Color(0xFFD6ECFF), dense: dense),
                      if (hasTrailer) _badge('تریلر', AppColors.primary, dense: dense),
                    ],
                  ),
                ),
                if (title.genres.isNotEmpty) Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Wrap(
                    alignment: WrapAlignment.start,
                    spacing: 3,
                    runSpacing: 2,
                    children: [_badge(title.genres.first.name, Colors.white, dense: dense)],
                  ),
                ),
                if (dub || sub) Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 3,
                    runSpacing: 2,
                    children: [
                      if (dub) _badge('دوبله', const Color(0xFFFFE45C), dense: dense),
                      if (sub) _badge('زیرنویس', const Color(0xFFD6ECFF), dense: dense),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ]);
      }),
    );
  }
}
