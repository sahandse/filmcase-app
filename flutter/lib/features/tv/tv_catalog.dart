import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import '../../core/api/api_client.dart';
import '../../core/di/service_locator.dart';
import '../../core/models/filmcase_models.dart';
import '../../core/family/family_mode.dart';

class TvDevice {
  static bool active = false;
  static Future<void> init() async {
    try { active = await const MethodChannel('filmcase/device').invokeMethod<bool>('isTv') ?? false; } catch (_) {}
  }
}

class TvShell extends StatelessWidget {
  const TvShell({super.key, required this.location, required this.child});
  final String location;
  final Widget child;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF181818),
    body: SafeArea(child: Row(children: [
      SizedBox(width: 76, child: Column(children: [
        const SizedBox(height: 22),
        Image.asset('assets/images/filmcase_logo.png', width: 44, height: 44),
        const SizedBox(height: 26),
        if (!FamilyMode.enabled.value) _nav(context, '/imdb', Icons.diamond_outlined, 'مرکز سینمایی'),
        _nav(context, '/search', Icons.search, 'جستجو'),
        _nav(context, '/home', Icons.home, 'خانه'),
        _nav(context, '/movies', Icons.list, 'فیلم‌ها'),
        _nav(context, '/series', Icons.tv, 'سریال‌ها'),
        const Spacer(),
        _nav(context, '/family', Icons.family_restroom, 'حالت کودک'),
        if (!FamilyMode.enabled.value) _nav(context, '/profile', Icons.person, 'پروفایل'),
        const SizedBox(height: 12),
      ])),
      Expanded(child: child),
    ])),
  );
  Widget _nav(BuildContext context, String path, IconData icon, String label) => Padding(
    padding: const EdgeInsets.all(6),
    child: TvFocusTile(selected: location == path, onPressed: () => context.go(path), child: SizedBox(height: 48, width: 54, child: Tooltip(message: label, child: Icon(icon, size: 26)))),
  );
}

class TvFocusTile extends StatefulWidget {
  const TvFocusTile({super.key, required this.child, required this.onPressed, this.onFocus, this.selected = false, this.autofocus = false});
  final Widget child;
  final VoidCallback onPressed;
  final ValueChanged<bool>? onFocus;
  final bool selected, autofocus;
  @override
  State<TvFocusTile> createState() => _TvFocusTileState();
}
class _TvFocusTileState extends State<TvFocusTile> {
  bool focused = false;
  @override
  Widget build(BuildContext context) => FocusableActionDetector(
    autofocus: widget.autofocus,
    onFocusChange: (value) {
      setState(() => focused = value);
      widget.onFocus?.call(value);
      if (value) Scrollable.ensureVisible(context, duration: const Duration(milliseconds: 150), alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd);
    },
    shortcuts: const {SingleActivator(LogicalKeyboardKey.select): ActivateIntent(), SingleActivator(LogicalKeyboardKey.enter): ActivateIntent()},
    actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) { widget.onPressed(); return null; })},
    child: GestureDetector(onTap: widget.onPressed, child: AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      decoration: BoxDecoration(color: widget.selected ? const Color(0xFF22263B) : Colors.transparent, borderRadius: BorderRadius.circular(10), border: Border.all(color: focused ? const Color(0xFF5664B5) : Colors.transparent, width: 3)),
      child: widget.child,
    )),
  );
}

class TvCatalog extends StatefulWidget {
  const TvCatalog({super.key, this.type = '', this.search = false});
  final String type;
  final bool search;
  @override
  State<TvCatalog> createState() => _TvCatalogState();
}
class _TvCatalogState extends State<TvCatalog> {
  List<MediaTitle> items = [];
  List<HomeSection> sections = [];
  MediaTitle? selected;
  bool loading = false, latin = false, keyboard = true, more = false;
  String? error, next;
  String query = '', sort = 'updated';
  int generation = 0;
  final scroll = ScrollController();
  bool get home => widget.type.isEmpty && !widget.search;
  @override
  void initState() { super.initState(); if (!widget.search) load(); }
  @override
  void dispose() { scroll.dispose(); super.dispose(); }
  Future<void> load({bool append = false}) async {
    if (append && (more || next == null)) return;
    final gen = ++generation;
    setState(() { loading = !append; more = append; error = null; });
    try {
      final api = sl<ApiClient>();
      final response = home ? await api.getRaw('/home') : append ? await api.getRaw(next!) : await api.getRaw('/titles', queryParams: {if (widget.type.isNotEmpty) 'type': widget.type, if (query.trim().isNotEmpty) 'q': query.trim(), if (query.trim().isNotEmpty) 'search': query.trim(), 'sort': sort});
      if (!response.isSuccessful) throw StateError('request');
      final decoded = jsonDecode(response.rawBody);
      if (!mounted || gen != generation) return;
      if (home) {
        final feed = HomeFeed.fromJson(decoded);
        final groups = [if (feed.banners.isNotEmpty) HomeSection(title: 'پیشنهادی', items: feed.banners), ...feed.sections];
        sections = groups.map((s) => HomeSection(title: s.title, items: s.items.where(FamilyMode.allows).toList())).where((s) => s.items.isNotEmpty).toList();
        items = sections.expand((s) => s.items).toList();
      } else {
        final page = PaginatedTitles.fromJson(decoded);
        final unique = <String,MediaTitle>{if (append) for (final t in items) (t.slug ?? t.displayTitle): t, for (final t in page.items.where(FamilyMode.allows)) (t.slug ?? t.displayTitle): t};
        items = unique.values.toList();
        final raw = page.nextPageUrl;
        final uri = raw == null ? null : Uri.parse('https://new.filmcase.ir/api/v1/titles').resolve(raw);
        final candidate = uri != null && uri.origin == 'https://new.filmcase.ir' ? uri.toString() : null;
        next = candidate == next && append ? null : candidate;
      }
      setState(() { selected = items.isEmpty ? null : items.first; loading = false; more = false; });
    } catch (_) {
      if (mounted && gen == generation) setState(() { loading = false; more = false; error = 'دریافت اطلاعات ناموفق بود'; });
    }
  }
  void open(MediaTitle t) { if (t.slug != null && FamilyMode.allows(t)) context.push('/detail/' + Uri.encodeComponent(t.slug!)); }
  Widget poster(MediaTitle t, {bool autofocus = false}) => TvFocusTile(
    autofocus: autofocus, onPressed: () => open(t), onFocus: (focused) { if (focused && mounted) setState(() => selected = t); },
    child: Column(children: [
      Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(7), child: SizedBox(width: double.infinity, child: CachedNetworkImage(imageUrl: t.posterUrl ?? '', fit: BoxFit.cover, errorWidget: (_, __, ___) => const ColoredBox(color: Color(0xFF252525), child: Icon(Icons.movie_outlined)))))),
      const SizedBox(height: 6),
      Text(t.displayTitle, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13)),
      Text([if (t.rating != null) '★ ' + t.rating.toString(), if (t.year != null) t.year.toString()].join(' | '), style: const TextStyle(color: Color(0xFFE9B949), fontSize: 11)),
    ]),
  );
  Widget hero(double height) {
    final t = selected;
    if (t == null) return SizedBox(height: height);
    return SizedBox(height: height, child: Stack(fit: StackFit.expand, children: [
      CachedNetworkImage(imageUrl: t.backdropUrl ?? t.posterUrl ?? '', fit: BoxFit.cover, alignment: Alignment.centerLeft, errorWidget: (_, __, ___) => const SizedBox()),
      const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.centerRight, end: Alignment.centerLeft, colors: [Color(0xFF181818), Color(0xDD181818), Color(0x33181818)]))),
      const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Color(0xFF181818)]))),
      Align(alignment: Alignment.centerRight, child: FractionallySizedBox(widthFactor: .53, child: Padding(padding: const EdgeInsets.all(22), child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(t.displayTitle, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold), maxLines: 2, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 10),
        Text([if (t.rating != null) 'IMDb ' + t.rating.toString(), if (t.year != null) t.year.toString()].join('  •  '), style: const TextStyle(color: Color(0xFFF5C518))),
        const SizedBox(height: 10),
        Text(t.overview ?? '', maxLines: 3, overflow: TextOverflow.ellipsis),
      ])))),
    ]));
  }
  Widget keys() {
    final letters = latin ? ['qwertyuiop','asdfghjkl','zxcvbnm'] : ['ابپتثجچحخد','ذرزژسشصضطظ','عغفقکگلمنوهی'];
    return Column(mainAxisSize: MainAxisSize.min, children: [
      for (final line in letters) Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (final ch in line.split('')) Flexible(child: Padding(padding: const EdgeInsets.all(3), child: TvFocusTile(onPressed: () => setState(() => query += ch), child: SizedBox(height: 42, width: 48, child: Center(child: Text(ch, style: const TextStyle(fontSize: 18))))))),
      ]),
      Wrap(spacing: 8, children: [
        TextButton(onPressed: () => setState(() => latin = !latin), child: const Text('FA / EN')),
        TextButton(onPressed: () => setState(() => query += ' '), child: const Text('فاصله')),
        TextButton(onPressed: () => setState(() { if (query.isNotEmpty) query = query.substring(0, query.length - 1); }), child: const Text('حذف')),
        FilledButton(onPressed: () { if (query.trim().length >= 2) { setState(() => keyboard = false); load(); } }, child: const Text('جستجو')),
      ]),
    ]);
  }
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
    final cardWidth = ((box.maxWidth - 64) / 6).clamp(90.0, 210.0).toDouble();
    final cardHeight = cardWidth * 1.65 + 40;
    return Column(children: [
      if (widget.search) Padding(padding: const EdgeInsets.all(14), child: OutlinedButton.icon(onPressed: () => setState(() => keyboard = !keyboard), icon: const Icon(Icons.search), label: Text(query.isEmpty ? 'جستجو...' : query))),
      if (widget.search && keyboard) keys(),
      if (!home && !widget.search) Row(children: [
        Padding(padding: const EdgeInsets.all(16), child: Text(widget.type == 'series' ? 'سریال‌ها' : 'فیلم‌های جدید', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
        TextButton(onPressed: () { setState(() => sort = sort == 'updated' ? 'rating' : 'updated'); load(); }, child: Text(sort == 'updated' ? 'مرتب‌سازی: جدیدترین' : 'مرتب‌سازی: امتیاز')),
      ]),
      if (loading) const LinearProgressIndicator(),
      if (error != null) TextButton(onPressed: () => load(), child: Text(error! + ' — تلاش مجدد')),
      Expanded(child: home ? ListView(controller: scroll, children: [
        hero(box.maxHeight * .42),
        for (final section in sections) ...[
          Padding(padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8), child: Text(section.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
          SizedBox(height: cardHeight, child: ListView.separated(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), itemCount: section.items.length, separatorBuilder: (_, __) => const SizedBox(width: 12), itemBuilder: (_, i) => SizedBox(width: cardWidth, child: poster(section.items[i], autofocus: section == sections.first && i == 0)))),
        ],
      ]) : GridView.builder(controller: scroll, padding: const EdgeInsets.all(16), gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 6, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: cardWidth / cardHeight), itemCount: items.length, itemBuilder: (_, i) => poster(items[i], autofocus: i == 0 && !widget.search))),
      if (!home && next != null) TextButton(onPressed: more ? null : () => load(append: true), child: const Text('نمایش بیشتر')),
      if (!loading && items.isEmpty && (!widget.search || !keyboard)) const Padding(padding: EdgeInsets.all(12), child: Text('عنوانی یافت نشد')),
    ]);
  });
}
