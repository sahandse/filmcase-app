import 'dart:async';

import 'package:filmcase/core/family/family_mode.dart';
import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:filmcase/core/theme/app_theme.dart';
import 'package:filmcase/core/ui/filmcase_poster.dart';
import 'package:filmcase/core/ui/filmcase_ui.dart';
import 'package:filmcase/core/ui/persian_date.dart';
import 'package:filmcase/core/search/catalogue_search.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'controller/cubit/search_cubit.dart';
import 'controller/cubit/search_state.dart';

class SearchView extends StatefulWidget {
  const SearchView({super.key, this.initialQuery});

  final String? initialQuery;

  @override
  State<SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<SearchView> {
  final _controller = TextEditingController();
  bool _filtersExpanded = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialQuery?.trim() ?? '';
    if (initial.length >= 2) {
      _controller.text = initial;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<SearchCubit>().onQueryChanged(initial);
        // trigger search after debounce? onQueryChanged schedules timer; also search immediately for initial
        if (mounted) {
          // cancel debounce by direct search
          context.read<SearchCubit>().search(record: true);
        }
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<MediaTitle> _visible(SearchState state) => state.results.where((t) {
        if (!FamilyMode.allows(t)) return false;
        if (state.audio.isNotEmpty && !t.hasVariant(state.audio)) return false;
        if (state.country.isNotEmpty && !t.countries.contains(state.country)) return false;
        if (state.language.isNotEmpty && !t.languages.contains(state.language)) return false;
        if (state.year > 0 && (t.year ?? 0) < state.year) return false;
        if (!matchesCatalogueGenres(t, state.genres)) return false;
        if (state.minRating > 0 && (t.rating ?? 0) < state.minRating) return false;
        if (isImdbQuery(_controller.text) && t.imdbId != null && normalizeCatalogueQuery(t.imdbId!) != normalizeCatalogueQuery(_controller.text)) return false;
        if (state.preset == 'rating' && (t.rating ?? 0) < 8) return false;
        if (state.preset == 'recent' && (t.year ?? 0) < DateTime.now().year - 3) return false;
        return true;
      }).toList();

  Widget _chips(List<Widget> children) => SizedBox(
        height: 48,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: children.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, i) => Center(child: children[i]),
        ),
      );

  void _open(BuildContext context, SearchCubit cubit, SearchState state, MediaTitle t) {
    final key = t.slug ?? t.id?.toString();
    if (key == null || key.isEmpty || !FamilyMode.allows(t)) return;
    final q = _controller.text.trim();
    if (q.length >= 2) {
      cubit.search(record: true);
    }
    context.push('/detail/${Uri.encodeComponent(key)}');
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SearchCubit, SearchState>(
      builder: (context, state) {
        final cubit = context.read<SearchCubit>();
        final visible = _visible(state);
        final genres = state.results.where(FamilyMode.allows).expand((t) => t.genres).map((g) => g.name).where((g) => g.isNotEmpty).toSet().take(12).toList();
        final countries = state.results.where(FamilyMode.allows).expand((t) => t.countries).toSet().toList()..sort();
        final hasFilters = state.preset.isNotEmpty || state.year > 0 || state.genres.isNotEmpty || state.minRating > 0 || state.audio.isNotEmpty || state.country.isNotEmpty || state.language.isNotEmpty;
        final query = _controller.text.trim();
        final suggestions = (FamilyMode.enabled.value ? const <String>[] : state.recent)
            .where((s) => query.isNotEmpty && s != query && normalizeCatalogueQuery(s).contains(normalizeCatalogueQuery(query)))
            .take(4)
            .toList();
        final width = MediaQuery.sizeOf(context).width;
        final columns = FilmcaseLayout.posterColumns(width);
        return Scaffold(
          appBar: AppBar(
            title: const Row(children: [
              Icon(Icons.search_rounded, color: AppColors.primary, size: 27),
              SizedBox(width: 8),
              Text('جستجو', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 24)),
            ]),
            actions: [
              IconButton(
                tooltip: 'فیلترهای بیشتر',
                icon: Icon(Icons.tune, color: _filtersExpanded ? AppColors.primary : AppColors.muted),
                onPressed: () => setState(() => _filtersExpanded = !_filtersExpanded),
              ),
            ],
          ),
          body: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
              child: TextField(
                controller: _controller,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'نام فارسی، انگلیسی یا IMDb ID',
                  fillColor: const Color(0xFF242424),
                  prefixIcon: const Icon(Icons.search, color: AppColors.primary),
                  suffixIcon: query.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close),
                          tooltip: 'پاک کردن',
                          onPressed: () {
                            _controller.clear();
                            cubit.onQueryChanged('');
                          },
                        ),
                ),
                onChanged: (v) {
                  cubit.onQueryChanged(v);
                  setState(() {});
                },
                onSubmitted: (_) => cubit.search(record: true),
              ),
            ),
            _chips([
              for (final entry in const {'': 'همه', 'movie': 'فیلم', 'series': 'سریال'}.entries)
                ChoiceChip(
                  label: Text(entry.value),
                  selected: state.type == entry.key,
                  onSelected: (_) {
                    cubit.setType(entry.key);
                  },
                ),
            ]),
            if (suggestions.isNotEmpty && !state.searched)
              _chips([
                for (final s in suggestions) ActionChip(avatar: const Icon(Icons.history, size: 15), label: Text(s), onPressed: () => cubit.chooseRecent(s)),
              ]),
            if (state.results.isNotEmpty && _filtersExpanded) ...[
              _chips([
                for (final entry in const {'': 'همه نتایج', 'rating': 'امتیاز ۸ به بالا', 'recent': 'سه سال اخیر'}.entries)
                  ChoiceChip(label: Text(entry.value), selected: state.preset == entry.key, onSelected: (_) => cubit.setPreset(entry.key)),
              ]),
              _chips([
                for (final entry in const {'': 'همه نسخه‌ها', 'dub': 'دوبله', 'sub': 'زیرنویس'}.entries)
                  ChoiceChip(label: Text(entry.value), selected: state.audio == entry.key, onSelected: (_) => cubit.setAudio(entry.key)),
              ]),
              if (countries.isNotEmpty)
                _chips([
                  ChoiceChip(label: const Text('همه کشورها'), selected: state.country.isEmpty, onSelected: (_) => cubit.setCountry('')),
                  for (final c in countries) ChoiceChip(label: Text(c), selected: state.country == c, onSelected: (_) => cubit.setCountry(c)),
                ]),
              if (state.results.where(FamilyMode.allows).expand((t) => t.languages).toSet().isNotEmpty)
                _chips([
                  ChoiceChip(label: const Text('همه زبان‌ها'), selected: state.language.isEmpty, onSelected: (_) => cubit.setLanguage('')),
                  for (final lang in state.results.where(FamilyMode.allows).expand((t) => t.languages).toSet().toList()..sort())
                    ChoiceChip(label: Text(lang), selected: state.language == lang, onSelected: (_) => cubit.setLanguage(lang)),
                ]),
              _chips([
                for (final year in [0, DateTime.now().year - 1, 2020, 2010])
                  ChoiceChip(label: Text(year == 0 ? 'همه سال‌ها' : '$year+'), selected: state.year == year, onSelected: (_) => cubit.setYear(year)),
              ]),
              _chips([
                for (final score in [0.0, 5.0, 6.0, 7.0, 8.0, 9.0])
                  ChoiceChip(
                    label: Text(score == 0 ? 'همه امتیازها' : 'امتیاز ${score.toStringAsFixed(0)}+'),
                    selected: state.minRating == score,
                    onSelected: (_) => cubit.setMinRating(score),
                  ),
              ]),
              if (genres.isNotEmpty)
                _chips([
                  ChoiceChip(label: const Text('همه ژانرها'), selected: state.genres.isEmpty, onSelected: (_) => cubit.clearGenres()),
                  for (final genre in genres)
                    FilterChip(
                      label: Text(genre),
                      selected: state.genres.contains(genre),
                      onSelected: (v) {
                        if (v) {
                          cubit.toggleGenre(genre);
                        } else {
                          cubit.toggleGenre(genre);
                        }
                      },
                    ),
                ]),
            ],
            if (hasFilters)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(children: [
                  const Expanded(child: Text('فیلتر روی نتایج دریافت‌شده', style: TextStyle(color: AppColors.muted, fontSize: 11))),
                  TextButton(onPressed: () => cubit.clearFilters(), child: const Text('حذف فیلترها')),
                ]),
              ),
            Expanded(
              child: state.loading
                  ? const FilmcaseLoading()
                  : state.error != null && state.results.isEmpty
                      ? FilmcaseRetry(onRetry: () => cubit.search(), title: 'دریافت نتایج ناموفق بود')
                      : query.isEmpty || query.length < 2
                          ? ListView(padding: const EdgeInsets.all(16), children: [
                              if (!FamilyMode.enabled.value && state.recent.isNotEmpty) ...[
                                Row(children: [
                                  const Text('جستجوهای اخیر', style: TextStyle(fontWeight: FontWeight.bold)),
                                  const Spacer(),
                                  TextButton(onPressed: () => cubit.saveHistoryEmpty(), child: const Text('پاک کردن همه')),
                                ]),
                                for (final value in state.recent)
                                  ListTile(
                                    leading: const Icon(Icons.history),
                                    title: Text(value),
                                    onTap: () {
                                      _controller.text = value;
                                      _controller.selection = TextSelection.collapsed(offset: value.length);
                                      cubit.chooseRecent(value);
                                    },
                                    trailing: IconButton(
                                      icon: const Icon(Icons.close),
                                      tooltip: 'حذف',
                                      onPressed: () => cubit.removeRecent(value),
                                    ),
                                  ),
                              ] else
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 48, horizontal: 20),
                                  child: Column(children: [
                                    Icon(Icons.search_rounded, size: 72, color: AppColors.primary),
                                    SizedBox(height: 18),
                                    Text('فیلم یا سریال مورد علاقه‌ات را پیدا کن', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                                    SizedBox(height: 8),
                                    Text('برای جستجو حداقل دو حرف وارد کنید', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)),
                                  ]),
                                ),
                            ])
                          : CustomScrollView(slivers: [
                              if (state.searched)
                                SliverToBoxAdapter(
                                  child: Padding(
                                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 4),
                                    child: Text('${toPersianDigits(visible.length)} نتیجه برای «$query»', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                                  ),
                                ),
                              if (state.searched && visible.isEmpty)
                                const SliverToBoxAdapter(
                                  child: Padding(padding: EdgeInsets.all(32), child: FilmcaseEmpty(icon: Icons.search_off, title: 'نتیجه‌ای یافت نشد', detail: 'نام یا فیلتر دیگری را امتحان کنید.')),
                                ),
                              SliverPadding(
                                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                                sliver: SliverGrid(
                                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columns, childAspectRatio: 0.54, crossAxisSpacing: 12, mainAxisSpacing: 18),
                                  delegate: SliverChildBuilderDelegate(
                                    (_, i) => FilmcasePosterCard(title: visible[i], onTap: () => _open(context, cubit, state, visible[i])),
                                    childCount: visible.length,
                                  ),
                                ),
                              ),
                              if (state.more)
                                const SliverToBoxAdapter(child: Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()))),
                              if (state.next != null && !state.more)
                                SliverToBoxAdapter(
                                  child: Center(
                                    child: TextButton(
                                      onPressed: () => cubit.search(append: true),
                                      child: Text(state.error == null ? 'نتایج بیشتر' : 'تلاش مجدد'),
                                    ),
                                  ),
                                ),
                              const SliverToBoxAdapter(child: SizedBox(height: 24)),
                            ]),
            ),
          ]),
        );
      },
    );
  }
}
