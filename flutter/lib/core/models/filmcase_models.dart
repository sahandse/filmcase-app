
/// Raw API response record (mirrors Kotlin RawApiResponse).
class RawApiResponse {
  RawApiResponse({
    required this.endpoint,
    required this.requestUrl,
    required this.statusCode,
    required this.durationMs,
    required this.rawBody,
    required this.prettyBody,
    this.errorMessage,
  });

  final String endpoint;
  final String requestUrl;
  final int statusCode;
  final int durationMs;
  final String rawBody;
  final String prettyBody;
  final String? errorMessage;

  bool get isSuccessful => statusCode >= 200 && statusCode < 300;
}

class Genre {
  Genre({required this.id, required this.name, this.slug});
  final int id;
  final String name;
  final String? slug;

  factory Genre.fromJson(Map<String, dynamic> json) => Genre(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: (json['name'] ?? json['title'] ?? '').toString(),
        slug: json['slug']?.toString(),
      );
}

class MediaTitle {
  MediaTitle({
    this.id,
    this.slug,
    this.title,
    this.originalTitle,
    this.type,
    this.posterUrl,
    this.backdropUrl,
    this.rating,
    this.year,
    this.genres = const [],
    this.overview,
    this.runtime,
    this.status,
    this.streams = const [],
  });

  final int? id;
  final String? slug;
  final String? title;
  final String? originalTitle;
  final String? type; // movie | series
  final String? posterUrl;
  final String? backdropUrl;
  final double? rating;
  final int? year;
  final List<Genre> genres;
  final String? overview;
  final int? runtime;
  final String? status;
  final List<Map<String, dynamic>> streams;

  String get displayTitle => title ?? originalTitle ?? '';

  factory MediaTitle.fromJson(Map<String, dynamic> json) {
    final genresRaw = json['genres'];
    final genres = <Genre>[];
    if (genresRaw is List) {
      for (final g in genresRaw) {
        if (g is Map<String, dynamic>) genres.add(Genre.fromJson(g));
        if (g is Map) genres.add(Genre.fromJson(Map<String, dynamic>.from(g)));
      }
    }
    return MediaTitle(
      id: (json['id'] as num?)?.toInt(),
      slug: json['slug']?.toString() ?? json['id']?.toString(),
      title: json['title']?.toString() ?? json['name']?.toString(),
      originalTitle: json['original_title']?.toString() ?? json['originalTitle']?.toString(),
      type: json['type']?.toString() ?? json['media_type']?.toString(),
      posterUrl: json['poster']?.toString() ?? json['poster_url']?.toString() ?? json['image']?.toString(),
      backdropUrl: json['backdrop']?.toString() ?? json['backdrop_url']?.toString() ?? json['cover']?.toString(),
      rating: (json['rating'] as num?)?.toDouble() ?? (json['vote_average'] as num?)?.toDouble(),
      year: (json['year'] as num?)?.toInt() ?? _parseYear(json['release_date']?.toString() ?? json['first_air_date']?.toString()),
      genres: genres,
      overview: json['overview']?.toString() ?? json['description']?.toString(),
      runtime: (json['runtime'] as num?)?.toInt(),
      status: json['status']?.toString(),
      streams: _parseStreams(json['streams']),
    );
  }

  static int? _parseYear(String? s) {
    if (s == null || s.length < 4) return null;
    return int.tryParse(s.substring(0, 4));
  }

  static List<Map<String, dynamic>> _parseStreams(dynamic raw) {
    final out = <Map<String, dynamic>>[];
    if (raw is List) {
      for (final e in raw) {
        if (e is Map) out.add(Map<String, dynamic>.from(e));
      }
    } else if (raw is Map) {
      for (final v in raw.values) {
        if (v is List) {
          for (final e in v) {
            if (e is Map) out.add(Map<String, dynamic>.from(e));
          }
        }
      }
    }
    return out;
  }
}

class HomeSection {
  HomeSection({required this.title, this.items = const [], this.type});
  final String title;
  final String? type;
  final List<MediaTitle> items;

  factory HomeSection.fromJson(Map<String, dynamic> json) {
    final itemsRaw = json['items'] ?? json['titles'] ?? json['data'];
    final items = <MediaTitle>[];
    if (itemsRaw is List) {
      for (final it in itemsRaw) {
        if (it is Map) items.add(MediaTitle.fromJson(Map<String, dynamic>.from(it)));
      }
    }
    return HomeSection(
      title: (json['title'] ?? json['name'] ?? '').toString(),
      type: json['type']?.toString(),
      items: items,
    );
  }
}

class HomeFeed {
  HomeFeed({this.banners = const [], this.sections = const [], this.raw});
  final List<MediaTitle> banners;
  final List<HomeSection> sections;
  final Map<String, dynamic>? raw;

  factory HomeFeed.fromJson(dynamic json) {
    final map = json is Map<String, dynamic> ? json : (json is Map ? Map<String, dynamic>.from(json) : <String, dynamic>{});
    final bannersRaw = map['banners'] ?? map['slider'] ?? map['featured'];
    final banners = <MediaTitle>[];
    if (bannersRaw is List) {
      for (final b in bannersRaw) {
        if (b is Map) banners.add(MediaTitle.fromJson(Map<String, dynamic>.from(b)));
      }
    }
    final sectionsRaw = map['sections'] ?? map['rows'] ?? map['data'];
    final sections = <HomeSection>[];
    if (sectionsRaw is List) {
      for (final s in sectionsRaw) {
        if (s is Map) sections.add(HomeSection.fromJson(Map<String, dynamic>.from(s)));
        if (s is List) {
          // fallback: treat as items
        }
      }
    }
    // If API returns top-level lists keyed by category
    if (sections.isEmpty) {
      for (final entry in map.entries) {
        if (entry.value is List) {
          final items = <MediaTitle>[];
          for (final it in entry.value as List) {
            if (it is Map) items.add(MediaTitle.fromJson(Map<String, dynamic>.from(it)));
          }
          if (items.isNotEmpty) {
            sections.add(HomeSection(title: entry.key, items: items));
          }
        }
      }
    }
    return HomeFeed(banners: banners, sections: sections, raw: map);
  }
}

class AppConfig {
  AppConfig({
    this.forceUpdate = false,
    this.maintenance = false,
    this.minVersion,
    this.latestVersion,
    this.message,
  });
  final bool forceUpdate;
  final bool maintenance;
  final String? minVersion;
  final String? latestVersion;
  final String? message;

  factory AppConfig.fromJson(Map<String, dynamic> json) => AppConfig(
        forceUpdate: json['force_update'] == true || json['forceUpdate'] == true,
        maintenance: json['maintenance'] == true,
        minVersion: json['min_version']?.toString() ?? json['minVersion']?.toString(),
        latestVersion: json['latest_version']?.toString() ?? json['latestVersion']?.toString(),
        message: json['message']?.toString(),
      );
}

class PaginatedTitles {
  PaginatedTitles({this.items = const [], this.nextPageUrl, this.page});
  final List<MediaTitle> items;
  final String? nextPageUrl;
  final int? page;

  factory PaginatedTitles.fromJson(dynamic json) {
    final map = json is Map<String, dynamic> ? json : (json is Map ? Map<String, dynamic>.from(json) : <String, dynamic>{});
    final itemsRaw = map['data'] ?? map['items'] ?? map['titles'] ?? map['results'];
    final items = <MediaTitle>[];
    if (itemsRaw is List) {
      for (final it in itemsRaw) {
        if (it is Map) items.add(MediaTitle.fromJson(Map<String, dynamic>.from(it)));
      }
    }
    return PaginatedTitles(
      items: items,
      nextPageUrl: map['next_page_url']?.toString() ?? map['nextPageUrl']?.toString() ?? map['next']?.toString(),
      page: (map['page'] as num?)?.toInt() ?? (map['current_page'] as num?)?.toInt(),
    );
  }
}
