import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html;
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xml/xml.dart';

/// Box Office Mojo and RSS cinema data.
@lazySingleton
class ImdbHubRemoteDataSource {
  ImdbHubRemoteDataSource(this._prefs);

  final SharedPreferences _prefs;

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

  Future<List<Map<String, dynamic>>> fetchRows(int tab) async {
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

  String cacheKey(int tab) => 'filmcase_cinema_cache_v3_$tab';

  Future<(List<Map<String, dynamic>>, DateTime?)> readCache(int tab) async {
    final key = cacheKey(tab);
    List<Map<String, dynamic>> cached = [];
    DateTime? cachedAt;
    try {
      final stored = jsonDecode(_prefs.getString(key) ?? '{}') as Map;
      cached = (stored['rows'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
      cachedAt = DateTime.fromMillisecondsSinceEpoch(stored['time'] as int);
    } catch (_) {}
    return (cached, cachedAt);
  }

  Future<void> writeCache(int tab, List<Map<String, dynamic>> rows) async {
    final key = cacheKey(tab);
    await _prefs.setString(key, jsonEncode({'rows': rows, 'time': DateTime.now().millisecondsSinceEpoch}));
  }
}

// Parsing helpers (top-level, tested).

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
    final url = _absolute(ImdbHubRemoteDataSource.boxOfficeUrl, path);
    if (seen.add(url)) urls.add(url);
  }
  return urls;
}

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
