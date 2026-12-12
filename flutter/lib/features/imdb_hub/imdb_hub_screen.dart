import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:html/parser.dart' as html;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

class ImdbHubScreen extends StatefulWidget {
  const ImdbHubScreen({super.key, this.initialTab=0});
  final int initialTab;
  @override
  State<ImdbHubScreen> createState() => _ImdbHubScreenState();
}

class _ImdbHubScreenState extends State<ImdbHubScreen> {
  static const urls = ['https://www.imdb.com/chart/boxoffice/', 'https://www.imdb.com/calendar/?region=US&type=MOVIE', 'https://www.imdb.com/news/movie/'];
  int _tab = 0, _generation = 0;
  bool _loading = true, _cached = false;
  String? _error;
  DateTime? _updated;
  List<Map<String,dynamic>> _rows = [];
  String _calendarQuery='';
  @override
  void initState() { super.initState(); _tab=widget.initialTab.clamp(0,2).toInt(); _load(); }

  Future<void> _load({bool refresh = false}) async {
    final generation = ++_generation;
    final tab = _tab;
    final key = 'filmcase_imdb_cache_v2_$tab';
    setState(() { _loading = true; _error = null; });
    final prefs = await SharedPreferences.getInstance();
    List<Map<String,dynamic>> cached = [];
    DateTime? cachedAt;
    try {
      final stored = jsonDecode(prefs.getString(key) ?? '{}') as Map;
      cached = (stored['rows'] as List).map((e) => Map<String,dynamic>.from(e as Map)).toList();
      cachedAt = DateTime.fromMillisecondsSinceEpoch(stored['time'] as int);
    } catch (_) {}
    if (!mounted || generation != _generation) return;
    if (cached.isNotEmpty && cachedAt != null && !refresh && DateTime.now().difference(cachedAt) < const Duration(minutes: 15)) {
      setState(() { _rows = cached; _cached = true; _updated = cachedAt; _loading = false; });
      return;
    }
    try {
      final response = await Dio(BaseOptions(connectTimeout: const Duration(seconds: 12), receiveTimeout: const Duration(seconds: 18), headers: {'Accept': 'text/html,application/xhtml+xml', 'User-Agent': 'Filmcase/1.0'})).get<String>(urls[tab], options: Options(responseType: ResponseType.plain));
      final body = response.data ?? '';
      if (body.length > 8000000) throw StateError('large response');
      final rows = parseCinemaFeed(body, tab);
      if (rows.isEmpty) throw StateError('empty feed');
      final now = DateTime.now();
      await prefs.setString(key, jsonEncode({'rows': rows, 'time': now.millisecondsSinceEpoch}));
      if (!mounted || generation != _generation) return;
      setState(() { _rows = rows; _cached = false; _updated = now; _loading = false; });
    } catch (_) {
      if (!mounted || generation != _generation) return;
      setState(() { _rows = cached; _cached = cached.isNotEmpty; _updated = cachedAt; _loading = false; _error = cached.isEmpty ? 'دریافت اطلاعات از IMDb امکان‌پذیر نبود.' : null; });
    }
  }

  Future<void> _copy(String url) async {
    await Clipboard.setData(ClipboardData(text: url));
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('لینک IMDb کپی شد')));
  }

  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFF5C518);
    final rows=_tab==1&&_calendarQuery.trim().isNotEmpty?_rows.where((item)=>str(item['title']).toLowerCase().contains(_calendarQuery.trim().toLowerCase())).toList():_rows;
    return Scaffold(
      appBar: AppBar(title: const Text('مرکز سینمایی IMDb'), actions: [
        IconButton(tooltip: 'بروزرسانی', icon: const Icon(Icons.refresh), onPressed: () => _load(refresh: true)),
        IconButton(tooltip: 'کپی لینک IMDb', icon: const Icon(Icons.link), onPressed: () => _copy(urls[_tab])),
      ]),
      body: Column(children: [
        Padding(padding:const EdgeInsets.fromLTRB(12,8,12,0),child:OutlinedButton.icon(onPressed:()=>context.push('/calendar'),icon:const Icon(Icons.calendar_today),label:const Text('تقویم سریال‌های فیلم کیس'))),
        SingleChildScrollView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.all(12), child: SegmentedButton<int>(
          segments: const [ButtonSegment(value: 0, label: Text('فروش سینما'), icon: Icon(Icons.emoji_events_outlined)), ButtonSegment(value: 1, label: Text('اکران'), icon: Icon(Icons.calendar_month)), ButtonSegment(value: 2, label: Text('اخبار'), icon: Icon(Icons.newspaper))],
          selected: {_tab}, showSelectedIcon: false, onSelectionChanged: (v) {
            if (_tab == v.first) return;
            setState(() { _tab = v.first; _rows = []; _updated = null; });
            _load();
          },
        )),
        if (_tab == 1)...[
          const Padding(padding:EdgeInsets.symmetric(horizontal:16),child:Text('تقویم اکران سینمایی آمریکا • تاریخ اکران، نه زمان افزودن به فیلم کیس',textAlign:TextAlign.center)),
          Padding(padding:const EdgeInsets.all(12),child:TextField(decoration:const InputDecoration(prefixIcon:Icon(Icons.search),hintText:'جستجو در تقویم اکران'),onChanged:(v)=>setState(()=>_calendarQuery=v))),
          if(!_loading&&_error==null&&rows.isEmpty)const Padding(padding:EdgeInsets.all(12),child:Text('عنوانی در تقویم یافت نشد')),
        ],
        if (_updated != null) Padding(padding: const EdgeInsets.all(8), child: Text((_cached ? 'داده ذخیره‌شده' : 'آخرین دریافت') + ' • ' + _updated!.toLocal().toString().substring(0,16), style: const TextStyle(fontSize: 11))),
        if (_loading) const LinearProgressIndicator(),
        Expanded(child: _error != null && _rows.isEmpty
          ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Text(_error!), TextButton(onPressed: () => _load(refresh: true), child: const Text('تلاش مجدد')), TextButton(onPressed: () => _copy(urls[_tab]), child: const Text('کپی لینک IMDb'))]))
          : RefreshIndicator(onRefresh: () => _load(refresh: true), child: ListView.builder(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.all(12), itemCount: rows.length, itemBuilder: (context, i) {
            final item = rows[i];
            final name = item['title']?.toString() ?? '';
            final poster = item['image']?.toString() ?? '';
            final date = item['date']?.toString() ?? '';
            final details = [if (str(item['rating']).isNotEmpty) '★ ' + str(item['rating']), if (str(item['weekend']).isNotEmpty) 'فروش هفته: ' + str(item['weekend']), if (str(item['total']).isNotEmpty) 'فروش کل: ' + str(item['total']), if (date.isNotEmpty) date, if (str(item['source']).isNotEmpty) str(item['source'])];
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (_tab == 1 && date.isNotEmpty && (i == 0 || rows[i-1]['date'] != item['date'])) Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Text(date, style: const TextStyle(fontWeight: FontWeight.bold, color: gold))),
              Card(child: Padding(padding: const EdgeInsets.all(10), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                ClipRRect(borderRadius: BorderRadius.circular(8), child: SizedBox(width: 76, height: 108, child: poster.isEmpty ? const Icon(Icons.movie_outlined) : CachedNetworkImage(imageUrl: poster, memCacheWidth: 240, maxWidthDiskCache: 360, fit: BoxFit.cover, errorWidget: (_, __, ___) => const Icon(Icons.movie_outlined)))),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text((_tab == 0 ? str(item['rank']) + '. ' : '') + name, style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(details.join(' • '), style: const TextStyle(fontSize: 12)),
                  Wrap(children: [
                    if (_tab != 2) TextButton(onPressed: () => context.go(Uri(path: '/search', queryParameters: {'q': name}).toString()), child: const Text('جستجو در فیلم کیس')),
                    TextButton(onPressed: () => _copy(item['url']?.toString() ?? urls[_tab]), child: const Text('کپی لینک')),
                  ]),
                ])),
              ]))),
            ]);
          }))),
      ]),
    );
  }
}

Map obj(dynamic v) => v is Map ? v : {};
String str(dynamic v) => v is String || v is num ? v.toString().trim() : '';
String first(List<dynamic> values) => values.map(str).firstWhere((s) => s.isNotEmpty, orElse: () => '');
String titleOf(Map m) => first([obj(m['titleText'])['text'], m['titleText'], obj(m['originalTitleText'])['text'], m['title'], m['name'], m['text']]);
String imageOf(Map m) => first([obj(m['primaryImage'])['url'], obj(m['imgModel'])['url'], obj(m['image'])['url'], m['image']]);
String money(dynamic v) {
  final m = obj(v), inner = obj(m['total']);
  return [first([m['amount'], inner['amount'], m['gross']]), first([m['currency'], inner['currency']])].where((s) => s.isNotEmpty).join(' ');
}
String imdbLink(String id, int tab) {
  if (RegExp(r'^tt\d+$').hasMatch(id)) return 'https://www.imdb.com/title/$id/';
  if (RegExp(r'^ni\d+$').hasMatch(id)) return 'https://www.imdb.com/news/$id/';
  return _ImdbHubScreenState.urls[tab];
}
List<Map<String,dynamic>> parseCinemaFeed(String body, int tab) {
  final doc = html.parse(body);
  final rows = <Map<String,dynamic>>[];
  final seen = <String>{};
  void add(Map<String,dynamic> row) {
    final name = html.parseFragment(str(row['title'])).text?.trim() ?? '';
    if (name.isEmpty || !seen.add(name + str(row['date']))) return;
    row['title'] = name;
    rows.add(row);
  }
  void visit(dynamic v, int depth) {
    if (depth > 40 || rows.length >= 100) return;
    if (v is List) {
      for (final item in v) { visit(item, depth + 1); }
    } else if (v is Map) {
      final node = obj(v['node'] ?? v);
      if (tab == 0 && (node.containsKey('weekendGross') || node.containsKey('lifetimeGross'))) {
        final t = obj(node['title'] ?? node);
        add({'title': titleOf(t), 'image': imageOf(t), 'url': imdbLink(str(t['id']), tab), 'rating': str(obj(t['ratingsSummary'])['aggregateRating']), 'weekend': money(node['weekendGross']), 'total': money(node['lifetimeGross'] ?? node['totalGross']), 'rank': v['currentRank'] ?? node['currentRank'] ?? rows.length + 1});
      } else if (tab == 1 && v['entries'] is List && str(v['group']).isNotEmpty) {
        for (final e in v['entries'] as List) {
          final t = obj(e);
          add({'title': titleOf(t), 'image': imageOf(t), 'date': str(v['group']), 'url': imdbLink(str(t['id']), tab)});
        }
      } else if (tab == 2 && (node.containsKey('articleTitle') || (node.containsKey('headline') && node.containsKey('date')))) {
        add({'title': first([obj(node['articleTitle'])['plainText'], node['articleTitle'], node['headline']]), 'image': imageOf(node), 'date': str(node['date']).split('T').first, 'source': first([obj(obj(node['source'])['homepage'])['label'], obj(node['source'])['label']]), 'url': imdbLink(str(node['id']), tab)});
      }
      for (final child in v.values) { visit(child, depth + 1); }
    }
  }
  final next = doc.querySelector('script#__NEXT_DATA__');
  if (next != null) { try { visit(jsonDecode(next.text), 0); } catch (_) {} }
  if (rows.isEmpty && tab != 1) {
    for (final script in doc.querySelectorAll('script[type="application/ld+json"]')) {
      try {
        final decoded = jsonDecode(script.text);
        for (final block in decoded is List ? decoded : [decoded]) {
          final list = obj(block)['itemListElement'];
          if (list is! List) continue;
          for (final raw in list) {
            final item = obj(obj(raw)['item'] ?? raw);
            final url = str(item['url']);
            add({'title': first([item['headline'], item['name']]), 'image': imageOf(item), 'url': url.startsWith('https://') ? url : _ImdbHubScreenState.urls[tab], if (tab == 0) 'rank': rows.length + 1, 'rating': str(obj(item['aggregateRating'])['ratingValue']), 'date': str(item['datePublished']).split('T').first});
          }
        }
      } catch (_) {}
    }
  }
  return rows.take(tab == 0 ? 15 : tab == 1 ? 100 : 30).toList();
}
