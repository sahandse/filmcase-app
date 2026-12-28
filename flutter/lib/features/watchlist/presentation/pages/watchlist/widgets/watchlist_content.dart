import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:filmcase/core/ui/filmcase_ui.dart';
import 'package:flutter/material.dart';

import 'watchlist_poster_grid.dart';
import 'watchlist_unknown_section.dart';

/// بدنه لیست علاقه‌مندی: حالت خالی، شبکه پوسترها و عنوان‌های ناموجود.
class WatchlistContent extends StatelessWidget {
  const WatchlistContent({
    super.key,
    required this.keys,
    required this.visible,
    required this.unknown,
    required this.tab,
    required this.tv,
    required this.columns,
    required this.onRefresh,
    required this.onOpen,
    required this.onMenu,
    required this.onRemove,
  });

  final List<String> keys;
  final List<MediaTitle> visible;
  final List<String> unknown;
  final int tab;
  final bool tv;
  final int columns;
  final Future<void> Function() onRefresh;
  final ValueChanged<MediaTitle> onOpen;
  final ValueChanged<MediaTitle> onMenu;
  final ValueChanged<String> onRemove;

  @override
  Widget build(BuildContext context) {
    if (keys.isEmpty) {
      return const FilmcaseEmpty(
        icon: Icons.favorite_border_rounded,
        title: 'لیست علاقه‌مندی‌های شما خالی است',
        detail: 'از صفحه هر عنوان، قلب را بزنید تا اینجا ذخیره شود.',
      );
    }
    if (visible.isEmpty && unknown.isEmpty) {
      return FilmcaseEmpty(
        icon: Icons.favorite_border_rounded,
        title: tab == 0 ? 'فیلمی در علاقه‌مندی‌ها نیست' : 'سریالی در علاقه‌مندی‌ها نیست',
        detail: 'از تب دیگر یا صفحه عنوان‌ها انتخاب کنید.',
      );
    }
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          WatchlistPosterGrid(
            titles: visible,
            columns: columns,
            tv: tv,
            tab: tab,
            onOpen: onOpen,
            onMenu: onMenu,
          ),
          if (unknown.isNotEmpty)
            SliverToBoxAdapter(
              child: WatchlistUnknownSection(keys: unknown, onRemove: onRemove),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }
}
