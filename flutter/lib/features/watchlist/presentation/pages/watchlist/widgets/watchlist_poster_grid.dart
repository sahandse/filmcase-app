import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:filmcase/core/ui/filmcase_poster.dart';
import 'package:filmcase/features/tv/tv_catalog.dart';
import 'package:flutter/material.dart';

/// شبکه پوسترهای لیست علاقه‌مندی.
class WatchlistPosterGrid extends StatelessWidget {
  const WatchlistPosterGrid({
    super.key,
    required this.titles,
    required this.columns,
    required this.tv,
    required this.tab,
    required this.onOpen,
    required this.onMenu,
  });

  final List<MediaTitle> titles;
  final int columns;
  final bool tv;
  final int tab;
  final ValueChanged<MediaTitle> onOpen;
  final ValueChanged<MediaTitle> onMenu;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: EdgeInsets.fromLTRB(tv ? 24 : 16, 18, tv ? 24 : 16, 8),
      sliver: SliverGrid(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          childAspectRatio: 0.58,
          crossAxisSpacing: tv ? 20 : 12,
          mainAxisSpacing: tv ? 24 : 18,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, i) {
            final title = titles[i];
            final card = FilmcasePosterCard(
              title: title,
              onTap: tv ? null : () => onOpen(title),
              onLongPress: tv ? null : () => onMenu(title),
            );
            if (!tv) return card;
            return TvFocusTile(
              autofocus: i == 0 && tab == 0,
              enlarge: true,
              onPressed: () => onOpen(title),
              onMenu: () => onMenu(title),
              child: card,
            );
          },
          childCount: titles.length,
        ),
      ),
    );
  }
}
