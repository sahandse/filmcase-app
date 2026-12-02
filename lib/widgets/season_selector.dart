import 'package:flutter/material.dart';
import '../models/episode_item.dart';
import '../theme/app_theme.dart';
import '../utils/persian_utils.dart';
import 'episode_card.dart';

class SeasonSelectorWidget extends StatefulWidget {
  final List<EpisodeItem> episodes;
  final Function(EpisodeItem) onEpisodePlay;
  final Function(EpisodeItem) onEpisodeDownload;

  const SeasonSelectorWidget({
    super.key,
    required this.episodes,
    required this.onEpisodePlay,
    required this.onEpisodeDownload,
  });

  @override
  State<SeasonSelectorWidget> createState() => _SeasonSelectorWidgetState();
}

class _SeasonSelectorWidgetState extends State<SeasonSelectorWidget> {
  late int _selectedSeason;
  late List<int> _availableSeasons;

  @override
  void initState() {
    super.initState();
    _extractSeasons();
  }

  @override
  void didUpdateWidget(SeasonSelectorWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.episodes != widget.episodes) {
      _extractSeasons();
    }
  }

  void _extractSeasons() {
    final seasonSet = widget.episodes.map((e) => e.season).toSet();
    _availableSeasons = seasonSet.toList()..sort();
    if (_availableSeasons.isEmpty) {
      _availableSeasons = [1];
    }
    _selectedSeason = _availableSeasons.first;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.episodes.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        alignment: Alignment.center,
        child: Text(
          'قسمتی برای این سریال ثبت نشده است.',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 13,
            fontFamily: AppTheme.fontFamily,
          ),
        ),
      );
    }

    // Filter episodes strictly by selected season
    final seasonEpisodes = widget.episodes
        .where((e) => e.season == _selectedSeason)
        .toList()
      ..sort((a, b) => a.episode.compareTo(b.episode));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Season Tabs Bar (Filimo Style)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Text(
                'فصل‌ها:',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  fontFamily: AppTheme.fontFamily,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 38,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _availableSeasons.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final seasonNum = _availableSeasons[index];
                      final isSelected = seasonNum == _selectedSeason;

                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedSeason = seasonNum;
                          });
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: isSelected ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isSelected ? Theme.of(context).colorScheme.primary : Colors.white.withValues(alpha: 0.08),
                            ),
                          ),
                          child: Text(
                            'فصل ${PersianUtils.toPersianDigits(seasonNum)}',
                            style: TextStyle(
                              color: isSelected ? Colors.black : Theme.of(context).colorScheme.onSurface,
                              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                              fontSize: 13,
                              fontFamily: AppTheme.fontFamily,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Episodes List for Selected Season Only
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: seasonEpisodes.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final ep = seasonEpisodes[index];
            return EpisodeCard(
              episode: ep,
              onPlay: () => widget.onEpisodePlay(ep),
              onDownload: () => widget.onEpisodeDownload(ep),
            );
          },
        ),
      ],
    );
  }
}
