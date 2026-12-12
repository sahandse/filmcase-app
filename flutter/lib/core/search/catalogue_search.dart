import 'dart:convert';

import '../api/api_client.dart';
import '../api/api_constants.dart';
import '../models/filmcase_models.dart';

String normalizeCatalogueQuery(String value) {
  const persian = '۰۱۲۳۴۵۶۷۸۹';
  const arabic = '٠١٢٣٤٥٦٧٨٩';
  var result = value.toLowerCase()
      .replaceAll('ي', 'ی').replaceAll('ى', 'ی').replaceAll('ك', 'ک')
      .replaceAll(RegExp(r'[\u0640\u064b-\u065f\u0670\u200e\u200f]'), '')
      .replaceAll(RegExp(r'[\u200c\u200d\u00a0]'), ' ');
  for (var i = 0; i < 10; i++) {
    result = result.replaceAll(persian[i], '$i').replaceAll(arabic[i], '$i');
  }
  return result.replaceAll(RegExp(r'\s+'), ' ').trim();
}

bool isImdbQuery(String value) => RegExp(r'^tt[0-9]{7,12}$').hasMatch(normalizeCatalogueQuery(value));

bool matchesCatalogueGenres(MediaTitle title, Set<String> selected) {
  final names = title.genres.map((g) => normalizeCatalogueQuery(g.name)).toSet();
  return selected.every((g) => names.contains(normalizeCatalogueQuery(g)));
}

int catalogueSearchRank(MediaTitle title, String query) {
  final q = normalizeCatalogueQuery(query);
  if (q.isEmpty) return 0;
  if (normalizeCatalogueQuery(title.imdbId ?? '') == q) return 6;
  if (isImdbQuery(q)) return 0;
  final names = [title.displayTitle, title.originalTitle ?? ''].map(normalizeCatalogueQuery);
  if (names.any((n) => n == q)) return 5;
  final compact = q.replaceAll(' ', '');
  final compactNames = names.map((n) => n.replaceAll(' ', ''));
  if (compactNames.any((n) => n == compact)) return 4;
  if (names.any((n) => n.startsWith(q))) return 3;
  if (names.any((n) => n.contains(q))) return 2;
  if (compactNames.any((n) => n.contains(compact))) return 1;
  return 0;
}

List<String> catalogueSearchQueries(String input) {
  final trimmed = input.trim();
  final q = normalizeCatalogueQuery(trimmed);
  if (q.length < 2) return const [];
  final terms = q.split(' ');
  final persian = RegExp(r'[\u0600-\u06ff]').hasMatch(q);
  if (!persian) return {q, if (trimmed.toLowerCase() != q) trimmed}.toList();
  final joined = q
      .replaceAllMapped(RegExp(r'(^| )(ن?می) (?=\S)'), (m) => '${m[1]}${m[2]}\u200c')
      .replaceAllMapped(RegExp(r' (های|ها|ترین|تر|ای|ام|ات|اش)(?= |$)'), (m) => '\u200c${m[1]}');
  final forms = <String>{
    q,
    if (joined != q) joined,
    if (normalizeCatalogueQuery(trimmed) == q && trimmed != q) trimmed,
    if (terms.length == 2) terms.join('\u200c'),
    if (terms.length == 2) terms.join(),
  };
  return forms.take(4).toList();
}

List<int> catalogueResultYears(Iterable<MediaTitle> titles) {
  return titles.map((t) => t.year).whereType<int>().where((y) => y > 0).toSet().toList()
    ..sort((a, b) => b.compareTo(a));
}

bool matchesCatalogueRelease(MediaTitle title, {String variant = '', int year = 0}) =>
    (variant.isEmpty || title.hasVariant(variant)) && (year == 0 || title.year == year);

class CatalogueSearchCursor {
  const CatalogueSearchCursor(this.query, {this.page = 1, this.url});
  final String query;
  final int page;
  final String? url;
}

class CatalogueSearchBatch {
  const CatalogueSearchBatch(this.items, this.next);
  final List<MediaTitle> items;
  final List<CatalogueSearchCursor> next;
}

List<MediaTitle> mergeCatalogueSearch(
    Iterable<MediaTitle> previous, Iterable<MediaTitle> incoming, String query) {
  String key(MediaTitle t) => t.slug ?? t.id?.toString() ??
      '${t.type}:${t.year}:${normalizeCatalogueQuery(t.displayTitle)}';
  final unique = <String, MediaTitle>{};
  for (final t in [...previous, ...incoming]) {
    if (catalogueSearchRank(t, query) > 0) unique.putIfAbsent(key(t), () => t);
  }
  final indexed = unique.values.toList().asMap().entries.toList()
    ..sort((a, b) {
      final order = catalogueSearchRank(b.value, query).compareTo(catalogueSearchRank(a.value, query));
      return order == 0 ? a.key.compareTo(b.key) : order;
    });
  return indexed.map((entry) => entry.value).toList();
}

CatalogueSearchCursor? nextCatalogueSearchPage(PaginatedTitles page, CatalogueSearchCursor current) {
  final base = Uri.parse('${ApiConstants.baseApiUrl}${ApiConstants.endpointTitles}');
  final rawNext = page.nextPageUrl;
  if (rawNext != null) {
    final rawUri = Uri.tryParse(rawNext);
    if (rawUri != null) {
      final uri = base.resolveUri(rawUri);
      if (uri.scheme == base.scheme && uri.host == base.host &&
          uri.port == base.port && uri.path == base.path && uri.userInfo.isEmpty) {
        final pageParam = int.tryParse(uri.queryParameters['page'] ?? '');
        final params = {...uri.queryParameters}..remove('q')..remove('search');
        final url = uri.replace(queryParameters: params).toString();
        if (url != current.url && (pageParam == null || pageParam > current.page)) {
          return CatalogueSearchCursor(current.query, page: pageParam ?? current.page + 1, url: url);
        }
      }
    }
  }
  final currentPage = page.page ?? current.page;
  if ((page.lastPage ?? 0) > currentPage && currentPage >= current.page) {
    return CatalogueSearchCursor(current.query, page: currentPage + 1);
  }
  return null;
}

Future<CatalogueSearchBatch> loadCatalogueSearch(
  ApiClient api, String query, {
  List<CatalogueSearchCursor>? cursors,
  Map<String, String> filters = const {},
}) async {
  final requests = cursors ?? catalogueSearchQueries(query).map((q) => CatalogueSearchCursor(q)).toList();
  Future<(PaginatedTitles?, CatalogueSearchCursor)> load(CatalogueSearchCursor cursor) async {
    try {
      final params = {
        ...filters, 'q': cursor.query, 'search': cursor.query,
        if (cursor.url == null && cursor.page > 1) 'page': '${cursor.page}',
      };
      final raw = await api.getRaw(cursor.url ?? ApiConstants.endpointTitles, queryParams: params);
      if (raw.isSuccessful) return (PaginatedTitles.fromJson(jsonDecode(raw.rawBody)), cursor);
    } catch (_) {
      // A spelling variant may fail independently. Keep its cursor available to retry.
    }
    return (null, cursor);
  }
  final pages = await Future.wait(requests.map(load));
  if (pages.isNotEmpty && pages.every((p) => p.$1 == null)) throw StateError('search_unavailable');
  final next = <CatalogueSearchCursor>[];
  final items = <MediaTitle>[];
  for (final (page, cursor) in pages) {
    if (page == null) {
      next.add(cursor);
    } else {
      items.addAll(page.items);
      final following = nextCatalogueSearchPage(page, cursor);
      if (following != null) next.add(following);
    }
  }
  return CatalogueSearchBatch(items, next);
}
