import 'package:filmcase/core/family/family_mode.dart';
import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:filmcase/core/theme/app_theme.dart';
import 'package:filmcase/core/ui/filmcase_ui.dart';
import 'package:filmcase/features/tv/tv_catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'controller/cubit/watchlist_cubit.dart';
import 'controller/cubit/watchlist_state.dart';
import 'widgets/watchlist_content.dart';
import 'widgets/watchlist_favorite_sheet.dart';
import 'widgets/watchlist_sync_banner.dart';
import 'widgets/watchlist_tabs.dart';

/// نمای صفحه لیست علاقه‌مندی (موبایل و تلویزیون).
class WatchlistView extends StatelessWidget {
  const WatchlistView({super.key});

  Future<void> _open(BuildContext context, MediaTitle title) async {
    if (title.slug == null || !FamilyMode.allows(title)) return;
    final cubit = context.read<WatchlistCubit>();
    await context.push('/detail/${Uri.encodeComponent(title.slug!)}');
    await cubit.load();
  }

  Future<void> _menu(BuildContext context, MediaTitle title) async {
    final key = title.slug ?? '';
    if (key.isEmpty || FamilyMode.enabled.value) return;
    final remove = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (ctx) => WatchlistFavoriteSheet(title: title),
    );
    if (remove == true && context.mounted) {
      await context.read<WatchlistCubit>().remove(key);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tv = TvDevice.active;
    return BlocBuilder<WatchlistCubit, WatchlistState>(
      builder: (context, state) {
        final cubit = context.read<WatchlistCubit>();
        final movies = <MediaTitle>[];
        final series = <MediaTitle>[];
        final unknown = <String>[];
        for (final key in state.keys) {
          final title = state.titles[key];
          if (title == null) {
            if (state.failed.contains(key)) unknown.add(key);
          } else if (title.type == 'series' || title.seasons.isNotEmpty) {
            series.add(title);
          } else {
            movies.add(title);
          }
        }
        final visible = state.tab == 0 ? movies : series;
        final busy = state.keys.isNotEmpty && state.titles.isEmpty && state.failed.isEmpty;
        final width = MediaQuery.sizeOf(context).width;
        final columns = tv
            ? (width < 900 ? 5 : width < 1400 ? 6 : 7)
            : FilmcaseLayout.posterColumns(width);

        final body = state.loading || busy
            ? const FilmcaseLoading()
            : Column(children: [
                if (state.signedIn)
                  WatchlistSyncBanner(onRefresh: () => cubit.load()),
                WatchlistTabs(
                  movieCount: movies.length,
                  seriesCount: series.length,
                  tab: state.tab,
                  onTabSelected: cubit.selectTab,
                ),
                Expanded(
                  child: WatchlistContent(
                    keys: state.keys,
                    visible: visible,
                    unknown: unknown,
                    tab: state.tab,
                    tv: tv,
                    columns: columns,
                    onRefresh: cubit.load,
                    onOpen: (title) => _open(context, title),
                    onMenu: (title) => _menu(context, title),
                    onRemove: cubit.remove,
                  ),
                ),
              ]);

        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            toolbarHeight: 68,
            titleSpacing: 16,
            title: const Row(children: [
              Icon(Icons.favorite_rounded, color: AppColors.primary, size: 28),
              SizedBox(width: 10),
              Text('علاقه‌مندی‌ها', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
            ]),
            actions: [
              IconButton(
                tooltip: 'بروزرسانی',
                icon: const Icon(Icons.refresh),
                onPressed: () => cubit.load(),
              ),
            ],
          ),
          body: body,
        );
      },
    );
  }
}
