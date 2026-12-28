import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:filmcase/core/theme/app_theme.dart';
import 'package:filmcase/core/ui/persian_date.dart';

import 'controller/cubit/imdb_hub_cubit.dart';
import 'controller/cubit/imdb_hub_state.dart';

class ImdbHubView extends StatelessWidget {
  const ImdbHubView({super.key});

  Future<void> _copy(BuildContext context, String url) async {
    await Clipboard.setData(ClipboardData(text: url));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('لینک منبع کپی شد')));
    }
  }

  String _displayDate(String raw, {bool weekday = false}) {
    final date = DateTime.tryParse(raw);
    return date == null ? toPersianDigits(raw) : persianDateLabel(date, includeWeekday: weekday);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ImdbHubCubit, ImdbHubState>(
      builder: (context, state) {
        final cubit = context.read<ImdbHubCubit>();
        final rows = state.tab == 1 && state.calendarQuery.trim().isNotEmpty
            ? state.rows.where((item) => str(item['title']).toLowerCase().contains(state.calendarQuery.trim().toLowerCase())).toList()
            : state.rows;
        return Scaffold(
          appBar: AppBar(
            title: const Text('دنیای سینما'),
            actions: [
              IconButton(tooltip: 'بروزرسانی', icon: const Icon(Icons.refresh), onPressed: () => cubit.load(refresh: true)),
              IconButton(tooltip: 'کپی لینک منبع', icon: const Icon(Icons.link), onPressed: () => _copy(context, ImdbHubUrls.url(state.tab))),
            ],
          ),
          body: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
              child: OutlinedButton.icon(
                onPressed: () => context.push('/calendar'),
                icon: const Icon(Icons.calendar_today, size: 18),
                label: const Text('تقویم سریال‌های فیلم کیس'),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.all(12),
              child: SegmentedButton<int>(
                style: SegmentedButton.styleFrom(
                  selectedBackgroundColor: AppColors.primary,
                  selectedForegroundColor: AppColors.onPrimary,
                  backgroundColor: AppColors.surface,
                  side: const BorderSide(color: AppColors.border),
                ),
                segments: const [
                  ButtonSegment(value: 0, label: Text('باکس آفیس'), icon: Icon(Icons.emoji_events_outlined)),
                  ButtonSegment(value: 1, label: Text('تاریخ اکران'), icon: Icon(Icons.calendar_month_outlined)),
                  ButtonSegment(value: 2, label: Text('اخبار'), icon: Icon(Icons.newspaper_rounded)),
                ],
                selected: {state.tab},
                showSelectedIcon: false,
                onSelectionChanged: (v) {
                  if (state.tab == v.first) return;
                  cubit.setTab(v.first);
                },
              ),
            ),
            if (state.tab == 0)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Text('فروش آخر هفته سینمای آمریکا • منبع: Box Office Mojo', textAlign: TextAlign.center, style: TextStyle(fontSize: 11.5, color: AppColors.muted)),
              ),
            if (state.tab == 1) ...[
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Text('تاریخ اکران سینمایی آمریکا • نه زمان افزودن به فیلم کیس', textAlign: TextAlign.center, style: TextStyle(fontSize: 11.5, color: AppColors.muted)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                child: TextField(
                  decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'جستجو در تقویم اکران'),
                  onChanged: (v) => cubit.setCalendarQuery(v),
                ),
              ),
              if (!state.loading && state.error == null && rows.isEmpty)
                const Padding(padding: EdgeInsets.all(12), child: Text('عنوانی در تقویم یافت نشد')),
            ],
            if (state.tab == 2)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Text('اخبار سینمای جهان • منبع: Variety و Deadline', textAlign: TextAlign.center, style: TextStyle(fontSize: 11.5, color: AppColors.muted)),
              ),
            if (state.updated != null)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(
                  (state.cached ? 'داده ذخیره‌شده' : 'آخرین دریافت') + ' • ' + persianDateLabel(state.updated!),
                  style: const TextStyle(fontSize: 11, color: AppColors.muted),
                ),
              ),
            if (state.loading) const LinearProgressIndicator(),
            Expanded(
              child: state.error != null && state.rows.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.cloud_off_outlined, size: 44, color: AppColors.muted),
                          const SizedBox(height: 10),
                          Text(state.error!, textAlign: TextAlign.center),
                          const SizedBox(height: 10),
                          ElevatedButton(onPressed: () => cubit.load(refresh: true), child: const Text('تلاش مجدد')),
                          TextButton(onPressed: () => _copy(context, ImdbHubUrls.url(state.tab)), child: const Text('کپی لینک منبع')),
                        ]),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: () => cubit.load(refresh: true),
                      child: ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(12),
                        itemCount: rows.length,
                        itemBuilder: (context, i) {
                          final item = rows[i];
                          final name = item['title']?.toString() ?? '';
                          final poster = item['image']?.toString() ?? '';
                          final date = item['date']?.toString() ?? '';
                          final details = <String>[
                            if (state.tab == 0 && str(item['rank']).isNotEmpty) 'رتبه ${toPersianDigits(str(item['rank']))}',
                            if (str(item['weekend']).isNotEmpty) 'فروش آخر هفته: ${formatBoxOffice(str(item['weekend']))}',
                            if (str(item['total']).isNotEmpty) 'فروش کل: ${formatBoxOffice(str(item['total']))}',
                            if (str(item['weeks']).isNotEmpty) 'هفته ${toPersianDigits(str(item['weeks']))}',
                            if (str(item['studio']).isNotEmpty) str(item['studio']),
                            if (state.tab != 0 && date.isNotEmpty) state.tab == 2 ? _displayDate(date) : '',
                          ].where((s) => s.isNotEmpty).toList();
                          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            if (state.tab == 1 && date.isNotEmpty && (i == 0 || rows[i - 1]['date'] != item['date']))
                              Padding(
                                padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
                                child: Text(_displayDate(date, weekday: true), style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary)),
                              ),
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(10),
                                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: SizedBox(
                                      width: 76,
                                      height: 108,
                                      child: poster.isEmpty
                                          ? const ColoredBox(color: AppColors.surface, child: Icon(Icons.movie_outlined, color: AppColors.muted))
                                          : CachedNetworkImage(
                                              imageUrl: poster,
                                              memCacheWidth: 240,
                                              maxWidthDiskCache: 360,
                                              fit: BoxFit.cover,
                                              errorWidget: (_, __, ___) => const ColoredBox(color: AppColors.surface, child: Icon(Icons.movie_outlined, color: AppColors.muted)),
                                            ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                      Text(name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                                      const SizedBox(height: 5),
                                      if (details.isNotEmpty)
                                        Text(details.join(' • '), style: const TextStyle(fontSize: 12, color: AppColors.muted, height: 1.6)),
                                      const SizedBox(height: 2),
                                      Wrap(spacing: 4, children: [
                                        if (state.tab != 2)
                                          TextButton(
                                            style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8), minimumSize: const Size(0, 36)),
                                            onPressed: () => context.go(Uri(path: '/search', queryParameters: {'q': name}).toString()),
                                            child: const Text('جستجو در فیلم کیس', style: TextStyle(fontSize: 12)),
                                          ),
                                        TextButton(
                                          style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8), minimumSize: const Size(0, 36)),
                                          onPressed: () => _copy(context, item['url']?.toString() ?? ImdbHubUrls.url(state.tab)),
                                          child: const Text('کپی لینک', style: TextStyle(fontSize: 12)),
                                        ),
                                      ]),
                                    ]),
                                  ),
                                ]),
                              ),
                            ),
                          ]);
                        },
                      ),
                    ),
            ),
          ]),
        );
      },
    );
  }
}

/// Helper to access urls list without importing datasource in view.
class ImdbHubUrls {
  static const urls = [
    'https://www.boxofficemojo.com/weekend/',
    'https://www.boxofficemojo.com/calendar/',
    'https://variety.com/c/film/',
  ];
  static String url(int tab) => urls[tab.clamp(0, 2)];
}

String str(dynamic v) => v is String || v is num ? v.toString().trim() : '';

