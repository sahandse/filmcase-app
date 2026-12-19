import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xml/xml.dart';

import '../../core/theme/app_theme.dart';
import '../../core/ui/persian_date.dart';

/// Cinema hub: weekly box office, release calendar and movie news.
///
/// IMDb blocks HTML requests from mobile clients, so this screen reads
/// BoxOfficeMojo for charts/calendar and film RSS feeds for news.
class ImdbHubScreen extends StatefulWidget {
  const ImdbHubScreen({super.key, this.initialTab = 0});
  final int initialTab;
  @override
  State<ImdbHubScreen> createState() => _ImdbHubScreenState();
}

class _ImdbHubScreenState extends State<ImdbHubScreen> {
  static const boxOfficeUrl = 'https://www.boxofficemojo.com/weekend/';
  static const calendarUrl = 'https://www.boxofficemojo.com/calendar/';
  static const newsUrl = 'https://variety.com/c/film/';
  static const urls = [boxOfficeUrl, calendarUrl, newsUrl];
  static const rssFeeds = [
    'https://variety.com/feed/',
    'https://deadline.com/feed/',
    'https://www.hollywoodreporter.com/feed/',
    'https://feeds.bbci.co.uk/news/entertainment_and_arts/rss.xml',
  ];

  int _tab = 0, _generation = 0;
  bool _loading = true, _cached = false;
  String? _error;
  DateTime? _updated;
  List<Map<String, dynamic>> _rows = [];
  String _calendarQuery = '';

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab.clamp(0, 2).toInt();
    _load();
  }

  @override
  void dispose() {
    ++_generation;
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _fetchRows(int tab) async {
    final dio = Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 12),
      receiveTimeout: const Duration(seconds: 18),
      followRedirects: true,
      headers: {
        'Accept': 'text/html,application/xhtml+xml,application/xml,text/xml,*/*',
        'User-Agent': 'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120 Mobile Safari/537.36',
      },
    ));
    Future<String> getText(String url) async {
      final response = await dio.get<String>(url, options: Options(responseType: ResponseType.plain));
      final body = response.data ?? '';
      if (body.length > 8000000) throw StateError('large response');
      return body;
    }

    if (tab == 0) {
      final indexBody = await getText(boxOfficeUrl);
      final candidates = boxOfficeWeekendUrls(indexBody);
      for (final url in candidates.take(4)) {
        final rows = parseBoxOfficeWeekend(await getText(url));
        if (rows.isNotEmpty) return rows;
      }
      throw StateError('empty box office');
    }
    if (tab == 1) {
      final rows = parseBoxOfficeCalendar(await getText(calendarUrl));
      if (rows.isNotEmpty) return rows;
      throw StateError('empty calendar');
    }
    for (final feed in rssFeeds) {
      try {
        final rows = parseRssFeed(await getText(feed));
        if (rows.isNotEmpty) return rows;
      } catch (_) {}
    }
    throw StateError('empty news');
  }

  Future<void> _load({bool refresh = false}) async {
    final generation = ++_generation;
    final tab = _tab;
    final key = 'filmcase_cinema_cache_v3_$tab';
    setState(() {
      _loading = true;
      _error = null;
    });
    final prefs = await SharedPreferences.getInstance();
    List<Map<String, dynamic>> cached = [];
    DateTime? cachedAt;
    try {
      final stored = jsonDecode(prefs.getString(key) ?? '{}') as Map;
      cached = (stored['rows'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
      cachedAt = DateTime.fromMillisecondsSinceEpoch(stored['time'] as int);
    } catch (_) {}
    if (!mounted || generation != _generation) return;
    if (cached.isNotEmpty && cachedAt != null && !refresh && DateTime.now().difference(cachedAt) < const Duration(minutes: 15)) {
      setState(() {
        _rows = cached;
        _cached = true;
        _updated = cachedAt;
        _loading = false;
      });
      return;
    }
    try {
      final rows = await _fetchRows(tab);
      final now = DateTime.now();
      await prefs.setString(key, jsonEncode({'rows': rows, 'time': now.millisecondsSinceEpoch}));
      if (!mounted || generation != _generation) return;
      setState(() {
        _rows = rows;
        _cached = false;
        _updated = now;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _rows = cached;
        _cached = cached.isNotEmpty;
        _updated = cachedAt;
        _loading = false;
        _error = cached.isEmpty ? 'دریافت اطلاعات سینمایی امکان‌پذیر نبود.' : null;
      });
    }
  }

  Future<void> _copy(String url) async {
    await Clipboard.setData(ClipboardData(text: url));
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('لینک منبع کپی شد')));
  }

  String _displayDate(String raw, {bool weekday = false}) {
    final date = DateTime.tryParse(raw);
    return date == null ? toPersianDigits(raw) : persianDateLabel(date, includeWeekday: weekday);
  }

  @override
  Widget build(BuildContext context) {
    final rows = _tab == 1 && _calendarQuery.trim().isNotEmpty
        ? _rows.where((item) => str(item['title']).toLowerCase().contains(_calendarQuery.trim().toLowerCase())).toList()
        : _rows;
    return Scaffold(
      appBar: AppBar(
        title: const Text('دنیای سینما'),
        actions: [
          IconButton(tooltip: 'بروزرسانی', icon: const Icon(Icons.refresh), onPressed: () => _load(refresh: true)),
          IconButton(tooltip: 'کپی لینک منبع', icon: const Icon(Icons.link), onPressed: () => _copy(urls[_tab])),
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
            selected: {_tab},
            showSelectedIcon: false,
            onSelectionChanged: (v) {
              if (_tab == v.first) return;
              setState(() {
                _tab = v.first;
                _rows = [];
                _updated = null;
              });
              _load();
            },
          ),
        ),
        if (_tab == 0)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text('فروش آخر هفته سینمای آمریکا • منبع: Box Office Mojo', textAlign: TextAlign.center, style: TextStyle(fontSize: 11.5, color: AppColors.muted)),
          ),
        if (_tab == 1) ...[
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text('تاریخ اکران سینمایی آمریکا • نه زمان افزودن به فیلم کیس', textAlign: TextAlign.center, style: TextStyle(fontSize: 11.5, color: AppColors.muted)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
            child: TextField(
              decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'جستجو در تقویم اکران'),
              onChanged: (v) => setState(() => _calendarQuery = v),
            ),
          ),
          if (!_loading && _error == null && rows.isEmpty)
            const Padding(padding: EdgeInsets.all(12), child: Text('عنوانی در تقویم یافت نشد')),
        ],
        if (_tab == 2)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text('اخبار سینمای جهان • منبع: Variety و Deadline', textAlign: TextAlign.center, style: TextStyle(fontSize: 11.5, color: AppColors.muted)),
          ),
        if (_updated != null)
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text(
              (_cached ? 'داده ذخیره‌شده' : 'آخرین دریافت') + ' • ' + persianDateLabel(_updated!),
              style: const TextStyle(fontSize: 11, color: AppColors.muted),
            ),
          ),
        if (_loading) const LinearProgressIndicator(),
        Expanded(
          child: _error != null && _rows.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.cloud_off_outlined, size: 44, color: AppColors.muted),
                      const SizedBox(height: 10),
                      Text(_error!, textAlign: TextAlign.center),
                      const SizedBox(height: 10),
                      ElevatedButton(onPressed: () => _load(refresh: true), child: const Text('تلاش مجدد')),
                      TextButton(onPressed: () => _copy(urls[_tab]), child: const Text('کپی لینک منبع')),
                    ]),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: () => _load(refresh: true),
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
                        if (_tab == 0 && str(item['rank']).isNotEmpty) 'رتبه ${toPersianDigits(str(item['rank']))}',
                        if (str(item['weekend']).isNotEmpty) 'فروش آخر هفته: ${formatBoxOffice(str(item['weekend']))}',
                        if (str(item['total']).isNotEmpty) 'فروش کل: ${formatBoxOffice(str(item['total']))}',
                        if (str(item['weeks']).isNotEmpty) 'هفته ${toPersianDigits(str(item['weeks']))}',
                        if (str(item['studio']).isNotEmpty) str(item['studio']),
                        if (_tab != 0 && date.isNotEmpty) _tab == 2 ? _displayDate(date) : '',
                      ].where((s) => s.isNotEmpty).toList();
                      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        if (_tab == 1 && date.isNotEmpty && (i == 0 || rows[i - 1]['date'] != item['date']))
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
                                    if (_tab != 2)
                                      TextButton(
                                        style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8), minimumSize: const Size(0, 36)),
                                        onPressed: () => context.go(Uri(path: '/search', queryParameters: {'q': name}).toString()),
                                        child: const Text('جستجو در فیلم کیس', style: TextStyle(fontSize: 12)),
                                      ),
                                    TextButton(
                                      style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8), minimumSize: const Size(0, 36)),
                                      onPressed: () => _copy(item['url']?.toString() ?? urls[_tab]),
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
  }
}

String str(dynamic v) => v is String || v is num ? v.toString().trim() : '';

String _absolute(String base, String href) {
  if (href.isEmpty) return base;
  try {
    return Uri.parse(base).resolve(href).toString();
  } catch (_) {
    return base;
  }
}

const Map<String, String> _englishMonths = {
  'jan': '01', 'feb': '02', 'mar': '03', 'apr': '04', 'may': '05', 'jun': '06',
  'jul': '07', 'aug': '08', 'sep': '09', 'oct': '10', 'nov': '11', 'dec': '12',
};

String? _isoDate(String raw) {
  final value = raw.trim();
  if (value.isEmpty) return null;
  final parsed = DateTime.tryParse(value);
  if (parsed != null) {
    return '${parsed.year.toString().padLeft(4, '0')}-${parsed.month.toString().padLeft(2, '0')}-${parsed.day.toString().padLeft(2, '0')}';
  }
  final dayFirst = RegExp(r'(\d{1,2})\s+([A-Za-z]{3,9}),?\s+(\d{4})').firstMatch(value);
  if (dayFirst != null) {
    final month = _englishMonths[dayFirst.group(2)!.substring(0, 3).toLowerCase()];
    if (month != null) {
      return '${dayFirst.group(3)}-$month-${dayFirst.group(1)!.padLeft(2, '0')}';
    }
  }
  final monthFirst = RegExp(r'([A-Za-z]{3,9})\s+(\d{1,2}),?\s+(\d{4})').firstMatch(value);
  if (monthFirst != null) {
    final month = _englishMonths[monthFirst.group(1)!.substring(0, 3).toLowerCase()];
    if (month != null) {
      return '${monthFirst.group(3)}-$month-${monthFirst.group(2)!.padLeft(2, '0')}';
    }
  }
  return null;
}

/// Weekend chart links, newest first, from BoxOfficeMojo's weekend index.
List<String> boxOfficeWeekendUrls(String body) {
  final doc = html.parse(body);
  final seen = <String>{};
  final urls = <String>[];
  for (final a in doc.querySelectorAll('a[href]')) {
    final href = a.attributes['href'] ?? '';
    final match = RegExp(r'^(?:https?://[^/]+)?(/weekend/\d{4}W\d+/?)').firstMatch(href);
    if (match == null) continue;
    final path = match.group(1)!;
    if (!path.endsWith('/')) continue;
    final url = _absolute(_ImdbHubScreenState.boxOfficeUrl, path);
    if (seen.add(url)) urls.add(url);
  }
  return urls;
}

/// Parses a BoxOfficeMojo weekend chart page (rank, weekend gross, total).
List<Map<String, dynamic>> parseBoxOfficeWeekend(String body) {
  final doc = html.parse(body);
  final rows = <Map<String, dynamic>>[];
  final seen = <String>{};
  for (final tr in doc.querySelectorAll('tr')) {
    final cells = tr.querySelectorAll('td');
    if (cells.length < 9) continue;
    final titleCell = cells.firstWhere(
      (c) => c.classes.contains('mojo-field-type-release'),
      orElse: () => cells[2],
    );
    final link = titleCell.querySelector('a');
    final title = link?.text.trim() ?? titleCell.text.trim();
    if (title.isEmpty || title == '-') continue;
    final weekend = cells[3].text.trim();
    if (weekend.isEmpty || weekend == '-') continue;
    if (!seen.add(title)) continue;
    rows.add({
      'title': title,
      'url': _absolute('https://www.boxofficemojo.com/', link?.attributes['href'] ?? ''),
      'rank': cells[0].text.trim(),
      'weekend': weekend,
      'total': cells.length > 8 ? cells[8].text.trim() : '',
      'weeks': cells.length > 9 ? cells[9].text.trim() : '',
      'studio': cells.length > 10 ? cells[10].text.trim() : '',
    });
    if (rows.length >= 15) break;
  }
  return rows;
}

/// Parses BoxOfficeMojo's release calendar grouped by date.
List<Map<String, dynamic>> parseBoxOfficeCalendar(String body) {
  final doc = html.parse(body);
  final rows = <Map<String, dynamic>>[];
  final seen = <String>{};
  String date = '';
  for (final tr in doc.querySelectorAll('tr')) {
    final label = tr.querySelector('.mojo-group-label-text')?.text.trim();
    if (label != null && label.isNotEmpty) {
      date = _isoDate(label) ?? label;
      continue;
    }
    dom.Element? releaseCell;
    for (final cell in tr.querySelectorAll('td')) {
      if (cell.classes.contains('mojo-field-type-release')) {
        releaseCell = cell;
        break;
      }
    }
    if (releaseCell == null) continue;
    final title = releaseCell.querySelector('h3')?.text.trim() ?? releaseCell.querySelector('a')?.text.trim() ?? '';
    if (title.isEmpty) continue;
    final key = '$title|$date';
    if (!seen.add(key)) continue;
    final link = releaseCell.querySelector('h3 a') ?? releaseCell.querySelector('a');
    final img = releaseCell.querySelector('img');
    final src = img?.attributes['src'] ?? img?.attributes['data-a-hires'] ?? '';
    rows.add({
      'title': title,
      'date': date,
      'url': _absolute('https://www.boxofficemojo.com/', link?.attributes['href'] ?? ''),
      'image': src.isEmpty ? '' : _absolute('https://www.boxofficemojo.com/', src),
    });
    if (rows.length >= 100) break;
  }
  return rows;
}

/// Parses RSS 2.0 or Atom feeds used for cinema news.
List<Map<String, dynamic>> parseRssFeed(String body) {
  final rows = <Map<String, dynamic>>[];
  final seen = <String>{};
  final XmlDocument doc;
  try {
    doc = XmlDocument.parse(body);
  } catch (_) {
    return rows;
  }
  final nodes = doc.descendants
      .whereType<XmlElement>()
      .where((e) => e.name.local == 'item' || e.name.local == 'entry');
  for (final node in nodes) {
    final elements = node.descendants.whereType<XmlElement>().toList();
    String? childText(List<String> names) {
      for (final el in elements) {
        if (!names.contains(el.name.local.toLowerCase())) continue;
        final text = el.innerText.trim();
        if (text.isNotEmpty) return text;
      }
      return null;
    }

    final title = (childText(['title']) ?? '').trim();
    if (title.isEmpty) continue;
    var link = '';
    for (final el in elements) {
      if (el.name.local.toLowerCase() != 'link') continue;
      final href = el.getAttribute('href')?.trim() ?? '';
      final text = el.innerText.trim();
      if (href.startsWith('http')) {
        link = href;
        break;
      }
      if (text.startsWith('http')) {
        link = text;
        break;
      }
    }
    if (link.isEmpty) continue;
    if (!seen.add(title)) continue;
    final dateRaw = childText(['pubdate', 'published', 'updated', 'date']) ?? '';
    final date = _isoDate(dateRaw) ?? dateRaw;
    var image = '';
    for (final el in elements) {
      final name = el.name.local.toLowerCase();
      final prefix = (el.name.prefix ?? '').toLowerCase();
      final media = prefix == 'media' && (name == 'content' || name == 'thumbnail');
      if (media || name == 'enclosure' || (prefix == 'itunes' && name == 'image')) {
        final url = el.getAttribute('url')?.trim() ?? '';
        if (url.startsWith('http') && (name != 'content' || (el.getAttribute('medium') ?? 'image') == 'image')) {
          image = url;
          break;
        }
      }
    }
    if (image.isEmpty) {
      for (final el in elements) {
        final name = el.name.local.toLowerCase();
        if (name == 'description' || name == 'encoded' || name == 'summary' || name == 'content') {
          final fragment = html.parseFragment(el.innerText);
          final img = fragment.querySelector('img');
          final src = img?.attributes['src']?.trim() ?? '';
          if (src.startsWith('http')) {
            image = src;
            break;
          }
        }
      }
    }
    rows.add({'title': title, 'url': link, 'date': date, 'image': image});
    if (rows.length >= 40) break;
  }
  return rows;
}
