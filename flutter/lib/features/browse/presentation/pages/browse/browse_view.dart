import 'dart:async';
import 'dart:math';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:filmcase/core/family/family_mode.dart';
import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:filmcase/core/theme/app_theme.dart';
import 'package:filmcase/core/ui/filmcase_poster.dart';
import 'package:filmcase/core/ui/filmcase_ui.dart';
import 'package:filmcase/core/ui/poster_badges.dart';

import 'controller/cubit/browse_cubit.dart';
import 'controller/cubit/browse_state.dart';

class BrowseView extends StatefulWidget {
  const BrowseView({super.key, required this.type});

  final String type;

  @override
  State<BrowseView> createState() => _BrowseViewState();
}

class _BrowseViewState extends State<BrowseView> {
  final _scroll = ScrollController();
  final _search = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scroll.hasClients && _scroll.position.extentAfter < 500) {
      final cubit = context.read<BrowseCubit>();
      if (cubit.state.moreError == null) {
        cubit.load(append: true);
      }
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  List<MediaTitle> get _visible {
    final cubit = context.read<BrowseCubit>();
    final s = cubit.state;
    final items = s.items.where((t) => FamilyMode.allows(t) && (s.country.isEmpty || t.countries.contains(s.country)) && (s.language.isEmpty || t.languages.contains(s.language)) && (s.minRating == 0 || (t.rating ?? 0) >= s.minRating) && (s.minYear == 0 || (t.year ?? 0) >= s.minYear) && (s.audio.isEmpty || t.hasVariant(s.audio))).toList();
    if (s.sort == 'updated') return catalogueUpdatedFirst(items);
    if (s.sort == 'year') items.sort((a, b) => (b.year ?? 0).compareTo(a.year ?? 0));
    if (s.sort == 'title') items.sort((a, b) => a.displayTitle.compareTo(b.displayTitle));
    return items;
  }

  Widget _chips(List<Widget> children) => SizedBox(
        height: 48,
        child: ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          scrollDirection: Axis.horizontal,
          itemCount: children.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, i) => Center(child: children[i]),
        ),
      );

  Future<void> _open(BuildContext context, BrowseCubit cubit, MediaTitle item) async {
    final key = item.slug ?? item.id?.toString();
    if (key != null && key.isNotEmpty) {
      await context.push('/detail/${Uri.encodeComponent(key)}');
      if (mounted) await cubit.load();
    }
  }

  Future<void> _bookmark(BuildContext context, BrowseCubit cubit, MediaTitle title) async {
    await cubit.bookmark(title);
  }

  Widget _poster(MediaTitle t, {bool list = false}) {
    final cubit = context.read<BrowseCubit>();
    final state = cubit.state;
    final canSave = !FamilyMode.enabled.value && (t.slug != null || t.id != null);
    final saved = state.saved.contains(t.slug ?? t.id?.toString());
    if (!list) return FilmcasePosterCard(title: t, onTap: () => _open(context, cubit, t), onLongPress: () => _quickMenu(context, cubit, t));
    final genre = t.genres.take(2).map((g) => g.name).join(' • ');
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: AppColors.border)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _open(context, cubit, t),
        onLongPress: () => _quickMenu(context, cubit, t),
        child: Row(children: [
          SizedBox(
            width: 96,
            height: 144,
            child: Stack(fit: StackFit.expand, children: [
              CachedNetworkImage(
                imageUrl: t.posterUrl ?? '',
                memCacheWidth: 240,
                maxWidthDiskCache: 480,
                fit: BoxFit.cover,
                errorWidget: (_, __, ___) => const ColoredBox(color: AppColors.surface, child: Icon(Icons.movie_outlined)),
              ),
              PosterBadges(title: t, compact: true),
            ]),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(t.displayTitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              if (genre.isNotEmpty) ...[const SizedBox(height: 6), Text(genre, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 12))],
              if (t.originalTitle != null && t.originalTitle != t.displayTitle) ...[
                const SizedBox(height: 4),
                Text(t.originalTitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 11)),
              ],
            ]),
          ),
          if (canSave)
            IconButton(
              tooltip: saved ? 'حذف از علاقه‌مندی‌ها' : 'افزودن به علاقه‌مندی‌ها',
              onPressed: () => _bookmark(context, cubit, t),
              icon: Icon(saved ? Icons.favorite : Icons.favorite_border, color: saved ? AppColors.primary : AppColors.muted),
            ),
          const Padding(padding: EdgeInsetsDirectional.only(end: 8), child: Icon(Icons.chevron_left, color: AppColors.muted)),
        ]),
      ),
    );
  }

  Widget _featured(MediaTitle t) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: InkWell(
          onTap: () => _open(context, context.read<BrowseCubit>(), t),
          borderRadius: BorderRadius.circular(18),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: AspectRatio(
              aspectRatio: 2.05,
              child: Stack(fit: StackFit.expand, children: [
                CachedNetworkImage(imageUrl: t.backdropUrl ?? t.posterUrl ?? '', memCacheWidth: 900, maxWidthDiskCache: 1080, fit: BoxFit.cover, errorWidget: (_, __, ___) => const ColoredBox(color: AppColors.surface)),
                const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black87]))),
                Positioned(top: 10, right: 10, child: Container(padding: const EdgeInsets.all(7), decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(8)), child: const Text('پیشنهاد این دسته', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 11)))),
                Positioned(bottom: 12, left: 12, right: 12, child: Row(children: [Expanded(child: Text(t.displayTitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold))), const Icon(Icons.arrow_circle_left_outlined, color: AppColors.primary, size: 38)])),
              ]),
            ),
          ),
        ),
      );

  Future<void> _quickMenu(BuildContext context, BrowseCubit cubit, MediaTitle t) async {
    if (!FamilyMode.allows(t)) return;
    final key = t.slug ?? t.id?.toString();
    if (key == null || key.isEmpty) return;
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(title: Text(t.displayTitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800))),
        ListTile(leading: const Icon(Icons.info_outline), title: const Text('جزئیات عنوان'), onTap: () => Navigator.pop(ctx, 'detail')),
        ListTile(leading: const Icon(Icons.play_circle_outline), title: const Text('انتخاب لینک پخش'), onTap: () => Navigator.pop(ctx, 'play')),
        if (!FamilyMode.enabled.value) ListTile(leading: Icon(cubit.state.saved.contains(key) ? Icons.bookmark : Icons.bookmark_border), title: Text(cubit.state.saved.contains(key) ? 'حذف از لیست تماشا' : 'افزودن به لیست تماشا'), onTap: () => Navigator.pop(ctx, 'save')),
      ])),
    );
    if (!mounted || !FamilyMode.allows(t)) return;
    if (action == 'save') {
      await cubit.bookmark(t);
      return;
    }
    if (action == 'detail') {
      await _open(context, cubit, t);
      return;
    }
    if (action == 'play') {
      await context.push(Uri(path: '/detail/' + Uri.encodeComponent(key), queryParameters: {'play': '1'}).toString());
      if (mounted) await cubit.load();
    }
  }

  Future<void> _filters(BuildContext context, BrowseCubit cubit) async {
    double value = context.read<BrowseCubit>().state.minRating;
    final result = await showModalBottomSheet<double>(
      context: context,
      builder: (context) => StatefulBuilder(builder: (context, update) => SafeArea(child: Padding(padding: const EdgeInsets.all(20), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('فیلتر پیشرفته', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        Text('حداقل امتیاز: ${value.toStringAsFixed(0)}'),
        Slider(value: value, min: 0, max: 10, divisions: 10, onChanged: (v) => update(() => value = v)),
        ElevatedButton(onPressed: () => Navigator.pop(context, value), child: const Text('اعمال فیلتر')),
      ])))),
    );
    if (result != null && mounted) {
      cubit.setMinRating(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<BrowseCubit, BrowseState>(
      builder: (context, state) {
        final cubit = context.read<BrowseCubit>();
        final items = _visible;
        final width = MediaQuery.sizeOf(context).width;
        final columns = FilmcaseLayout.posterColumns(width, dense: state.mode == 1);
        final countries = state.items.where(FamilyMode.allows).expand((t) => t.countries).toSet().toList()..sort();
        final active = state.minYear > 0 || state.country.isNotEmpty || state.genre != null || state.audio.isNotEmpty || state.sort.isNotEmpty || state.minRating > 0 || _search.text.isNotEmpty;
        return Scaffold(
          appBar: AppBar(
            title: Text(widget.type == 'movie' ? 'فیلم‌ها' : 'سریال‌ها'),
            actions: [
              IconButton(tooltip: 'جستجو', icon: const Icon(Icons.search), onPressed: () => cubit.setShowSearch(!state.showSearch)),
              if (items.isNotEmpty) IconButton(tooltip: 'انتخاب تصادفی', icon: const Icon(Icons.casino_outlined, color: AppColors.primary), onPressed: () => _open(context, cubit, items[Random().nextInt(items.length)])),
              PopupMenuButton<String>(tooltip: 'مرتب‌سازی', icon: const Icon(Icons.sort), onSelected: (s) {
                cubit.setSort(s);
              }, itemBuilder: (_) => const [
                PopupMenuItem(value: '', child: Text('پیش‌فرض')),
                PopupMenuItem(value: 'rating', child: Text('بیشترین امتیاز')),
                PopupMenuItem(value: 'updated', child: Text('آخرین بروزرسانی')),
                PopupMenuItem(value: 'year', child: Text('سال انتشار')),
                PopupMenuItem(value: 'title', child: Text('نام')),
              ]),
              IconButton(tooltip: 'فیلترهای بیشتر', icon: Icon(Icons.tune, color: state.expandedFilters ? AppColors.primary : null), onPressed: () => cubit.setExpandedFilters(!state.expandedFilters)),
              IconButton(tooltip: 'نوع نمایش', icon: Icon(state.mode == 2 ? Icons.view_list : Icons.grid_view), onPressed: () => cubit.setMode((state.mode + 1) % 3)),
            ],
          ),
          body: Column(children: [
            if (state.showSearch) Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 8), child: TextField(
              controller: _search,
              decoration: const InputDecoration(hintText: 'جستجو در آرشیو', prefixIcon: Icon(Icons.search)),
              onChanged: (_) {
                _debounce?.cancel();
                _debounce = Timer(const Duration(milliseconds: 450), () {
                  if (mounted) {
                    cubit.setQuery(_search.text);
                    cubit.load();
                  }
                });
              },
            )),
            _chips([
              FilterChip(avatar: const Icon(Icons.workspace_premium, color: Color(0xFFF5C518), size: 18), label: const Text('امتیاز ۸ به بالا'), selected: state.minRating == 8, onSelected: (v) => cubit.setMinRating(v ? 8 : 0)),
              FilterChip(avatar: const Icon(Icons.local_fire_department, color: AppColors.primary, size: 18), label: const Text('تازه‌ترین‌ها'), selected: state.sort == 'updated', onSelected: (v) {
                cubit.setSort(v ? 'updated' : '');
              }),
              FilterChip(avatar: const Icon(Icons.mic, color: Colors.green, size: 18), label: const Text('دوبله منتخب'), selected: state.audio == 'dub' && state.sort == 'rating', onSelected: (v) {
                cubit.setAudio(v ? 'dub' : '');
                if (v) cubit.setSort('rating');
              }),
            ]),
            _chips([for (final entry in const {'': 'همه نسخه‌ها', 'dub': 'دوبله فارسی', 'sub': 'زیرنویس فارسی'}.entries)
              ChoiceChip(label: Text(entry.value), selected: state.audio == entry.key, onSelected: (_) {
                cubit.setAudio(entry.key);
                cubit.load();
              })]),
            if (state.expandedFilters) ...[
              _chips([for (final year in [0, DateTime.now().year - 1, 2020, 2010]) ChoiceChip(label: Text(year == 0 ? 'همه سال‌ها' : 'از $year'), selected: state.minYear == year, onSelected: (_) => cubit.setMinYear(year))]),
              if (state.genres.isNotEmpty) _chips([
                ChoiceChip(label: const Text('همه'), selected: state.genre == null, onSelected: (_) {
                  cubit.setGenre(null);
                }),
                for (final genre in state.genres) ChoiceChip(label: Text(genre.name), selected: state.genre == genre, onSelected: (_) {
                  cubit.setGenre(genre);
                }),
              ]),
              if (countries.isNotEmpty) _chips([
                ChoiceChip(label: const Text('همه کشورها'), selected: state.country.isEmpty, onSelected: (_) => cubit.setCountry('')),
                for (final country in countries) ChoiceChip(label: Text(country), selected: state.country == country, onSelected: (_) => cubit.setCountry(country)),
              ]),
              if (state.items.where(FamilyMode.allows).expand((t) => t.languages).toSet().isNotEmpty) _chips([
                ChoiceChip(label: const Text('همه زبان‌ها'), selected: state.language.isEmpty, onSelected: (_) => cubit.setLanguage('')),
                for (final lang in state.items.where(FamilyMode.allows).expand((t) => t.languages).toSet().toList()..sort()) ChoiceChip(label: Text(lang), selected: state.language == lang, onSelected: (_) => cubit.setLanguage(lang)),
              ]),
            ],
            if (!state.loading) Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Row(children: [
              Expanded(child: Text('${items.length} عنوان • ${active ? 'فیلتر فعال' : 'همه عناوین'}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 12))),
              if (active) TextButton(onPressed: () => cubit.reset(), child: const Text('حذف فیلترها')),
            ])),
            Expanded(child: state.loading
                ? const FilmcaseLoading()
                : state.error != null
                    ? FilmcaseRetry(onRetry: () => cubit.load())
                    : RefreshIndicator(onRefresh: () => cubit.load(), child: CustomScrollView(
                        controller: _scroll,
                        physics: const AlwaysScrollableScrollPhysics(),
                        slivers: [
                          if (items.isEmpty) const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.all(32), child: FilmcaseEmpty(icon: Icons.search_off, title: 'عنوانی یافت نشد', detail: 'فیلترهای دیگر را امتحان کنید.'))),
                          if (items.isNotEmpty && state.mode == 0 && !active) SliverToBoxAdapter(child: _featured(items.first)),
                          if (state.mode == 2)
                            SliverPadding(padding: const EdgeInsets.all(16), sliver: SliverList(delegate: SliverChildBuilderDelegate((_, i) => Padding(padding: const EdgeInsets.only(bottom: 12), child: _poster(items[i], list: true)), childCount: items.length)))
                          else
                            SliverPadding(padding: const EdgeInsets.all(16), sliver: SliverGrid(gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columns, childAspectRatio: state.mode == 1 ? 0.50 : 0.54, crossAxisSpacing: 12, mainAxisSpacing: 18), delegate: SliverChildBuilderDelegate((_, i) => _poster(items[i]), childCount: items.length))),
                          if (state.more) const SliverToBoxAdapter(child: Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()))),
                          if (state.next != null && !state.more) SliverToBoxAdapter(child: Center(child: TextButton(onPressed: () => cubit.load(append: true), child: Text(state.moreError ?? 'بارگذاری بیشتر')))),
                          const SliverToBoxAdapter(child: SizedBox(height: 24)),
                        ],
                      ))),
          ]),
        );
      },
    );
  }
}
