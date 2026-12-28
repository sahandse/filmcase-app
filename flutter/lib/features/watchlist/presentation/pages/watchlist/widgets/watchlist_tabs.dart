import 'package:flutter/material.dart';

import 'watchlist_tab_button.dart';

/// ردیف تب‌های فیلم‌ها و سریال‌ها در لیست علاقه‌مندی.
class WatchlistTabs extends StatelessWidget {
  const WatchlistTabs({
    super.key,
    required this.movieCount,
    required this.seriesCount,
    required this.tab,
    required this.onTabSelected,
  });

  final int movieCount;
  final int seriesCount;
  final int tab;
  final ValueChanged<int> onTabSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
      child: Row(children: [
        WatchlistTabButton(
          label: 'فیلم‌ها',
          count: movieCount,
          selected: tab == 0,
          onTap: () => onTabSelected(0),
        ),
        const SizedBox(width: 18),
        WatchlistTabButton(
          label: 'سریال‌ها',
          count: seriesCount,
          selected: tab == 1,
          onTap: () => onTabSelected(1),
        ),
      ]),
    );
  }
}
