int? catalogueInt(dynamic value)=>int.tryParse(value?.toString()??'')??(value is num&&value.isFinite&&value==value.roundToDouble()?value.toInt():null);

String mediaQualityLabel(Map<String,dynamic> s){
  final raw=(s['quality_label']??s['quality']??'').toString().trim();
  return raw.isEmpty||raw.toUpperCase()=='N/A'?'اصلی':raw;
}
String mediaSizeLabel(Map<String,dynamic> s){
  if(isHlsMedia(s))return '';
  final label=(s['size_label']??s['size']??'').toString().trim();
  if(label.isNotEmpty&&label.toUpperCase()!='N/A'&&double.tryParse(label)==null)return label;
  final bytes=num.tryParse((s['size_bytes']??'').toString());
  if(bytes==null||!bytes.isFinite||bytes<=0)return '';
  if(bytes>=1073741824)return (bytes/1073741824).toStringAsFixed(2)+' GB';
  return (bytes/1048576).toStringAsFixed(1)+' MB';
}
String mediaSelectionKey(Map<String,dynamic> s)=>mediaVersionLabel(s)+'|'+mediaQualityLabel(s);
Map<String,List<Map<String,dynamic>>> groupMediaSources(List<Map<String,dynamic>> sources){
  final groups=<String,List<Map<String,dynamic>>>{};
  for(final s in sources){
    final label=mediaVersionLabel(s);
    groups.putIfAbsent(label.isEmpty?'نسخه اصلی / نامشخص':label,()=>[]).add(s);
  }
  return groups;
}
/// HLS is an online playback format, not a language variant.
bool isHlsMedia(Map<String,dynamic> stream){
  final url=(stream['url']??stream['stream_url']??stream['hls_url']??'').toString().toLowerCase();
  final format=[stream['format'],stream['protocol'],stream['type'],stream['variant'],stream['mime_type'],stream['content_type'],stream['mime'],stream['extension']].map((v)=>v?.toString().trim().toLowerCase()??'');
  return url.contains('.m3u8')||format.any((v)=>v=='hls'||v=='m3u8'||v=='application/vnd.apple.mpegurl'||v=='application/x-mpegurl'||v=='audio/mpegurl'||v=='audio/x-mpegurl'||v=='mpegurl'||v=='application/mpegurl');
}
bool mediaHasVariant(Map<String,dynamic> stream,String variant){
  if(isHlsMedia(stream))return false;
  final tag=[stream['variant'],stream['audio_tag'],stream['language'],stream['version']].join(' ').toLowerCase();
  return variant=='dub'?tag.contains('dub')||tag.contains('دوبله'):variant=='sub'&&(tag.contains('sub')||tag.contains('زیرنویس'));
}
String mediaVersionLabel(Map<String,dynamic> stream){
  if(isHlsMedia(stream))return 'پخش آنلاین HLS';
  return [if(mediaHasVariant(stream,'dub'))'دوبله فارسی',if(mediaHasVariant(stream,'sub'))'زیرنویس فارسی'].join(' • ');
}
/// Accept only explicit, public HTTPS artwork URLs from catalogue metadata.
String? catalogueArtwork(dynamic raw) {
  if(raw is! String)return null;
  final uri=Uri.tryParse(raw.trim());
  if(uri==null||uri.scheme!='https'||uri.host.isEmpty||uri.userInfo.isNotEmpty)return null;
  return uri.toString();
}

class CataloguePerson {
  const CataloguePerson(this.name,{this.imageUrl});
  final String name;
  final String? imageUrl;
  static List<CataloguePerson> parse(dynamic raw){
    final list=raw is List?raw:raw is String?raw.split(RegExp(r'[,،]')):const [];
    final found=<String,CataloguePerson>{};
    for(final item in list){
      final name=(item is Map?item['name']??item['title']??'':item).toString().trim();
      if(name.isEmpty||name.toUpperCase()=='N/A')continue;
      final image=item is Map?catalogueArtwork(item['profile_url']??item['image_url']??item['photo_url']):null;
      if(!found.containsKey(name)||image!=null)found[name]=CataloguePerson(name,imageUrl:image);
    }
    return found.values.toList();
  }
}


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
  Genre({required this.id, required this.name, this.slug,this.total});
  final int? total;
  final int id;
  final String name;
  final String? slug;

  factory Genre.fromJson(Map<String, dynamic> json) => Genre(
        id: catalogueInt(json['id']) ?? 0,
        name: (json['name'] ?? json['title'] ?? '').toString(),
        slug: json['slug']?.toString(),
        total: catalogueInt(json['titles_count']??json['total']??json['count']),
      );
}

class MediaEpisode {
  MediaEpisode({
    required this.id,
    this.number,
    this.label,
    this.name,
    this.stillUrl,
    this.publishedAt,
    this.runtime,
    this.streams = const [],
  });

  final int id;
  final int? number;
  final String? label;
  final String? name;
  final String? stillUrl;
  final DateTime? publishedAt;
  bool isRecentAt(DateTime now){final date=publishedAt;if(date==null)return false;final age=now.difference(date);return !age.isNegative&&age< const Duration(days:7);}
  final int? runtime;
  final List<Map<String, dynamic>> streams;

  String get displayLabel {
    final lbl = label?.trim();
    if (lbl != null && lbl.isNotEmpty) return lbl;
    if (number != null) return 'قسمت $number';
    return name ?? 'قسمت';
  }

  factory MediaEpisode.fromJson(Map<String, dynamic> json) => MediaEpisode(
        id: catalogueInt(json['id']) ?? 0,
        number: catalogueInt(json['number']),
        label: json['label']?.toString(),
        name: json['name']?.toString(),
        stillUrl: json['still_url']?.toString(),
        publishedAt: DateTime.tryParse((json['published_at']??json['released']??json['release_date']??json['air_date']??'').toString()),
        runtime: int.tryParse((json['runtime'] ?? json['duration_minutes'] ?? '').toString()),
        streams: MediaTitle.parseStreams(json['streams']),
      );
}

class MediaSeason {
  MediaSeason({
    required this.id,
    this.number,
    this.name,
    this.year,
    this.episodes = const [],
  });

  final int id;
  final int? number;
  final String? name;
  final int? year;
  final List<MediaEpisode> episodes;

  String get displayName {
    final n = name?.trim();
    if (n != null && n.isNotEmpty) return n;
    return 'فصل ${number ?? 1}';
  }

  factory MediaSeason.fromJson(Map<String, dynamic> json) {
    final epsRaw = json['episodes'];
    final episodes = <MediaEpisode>[];
    if (epsRaw is List) {
      for (final e in epsRaw) {
        if (e is Map) {
          episodes.add(MediaEpisode.fromJson(Map<String, dynamic>.from(e)));
        }
      }
    }
    return MediaSeason(
      id: catalogueInt(json['id']) ?? 0,
      number: catalogueInt(json['number']),
      name: json['name']?.toString(),
      year: catalogueInt(json['year']),
      episodes: episodes,
    );
  }
}

class MediaTitle {
  MediaTitle({
    this.id,
    this.slug,
    this.title,
    this.originalTitle,
    this.ageRating,
    this.type,
    this.posterUrl,
    this.backdropUrl,
    this.logoUrl,
    this.trailerUrl,
    this.rating,
    this.imdbRating,
    this.imdbId,
    this.year,
    this.updatedAt,
    this.releaseLabel,
    this.releaseDate,
    this.boxOffice,
    this.metascore,
    this.rtScore,
    this.imdbVotes,
    this.awards,
    this.production,
    this.languages=const [],
    this.totalSeasons,
    this.genres = const [],
    this.overview,
    this.runtime,
    this.status,
    this.countries = const [],
    this.variants = const [],
    this.streams = const [],
    this.seasons = const [],
  });

  final int? id;
  final String? slug;
  final String? title;
  final String? originalTitle;
  final String? ageRating;
  final String? type; // movie | series
  final String? posterUrl;
  final String? backdropUrl;
  final String? logoUrl;
  final String? trailerUrl;
  final double? rating, imdbRating;
  final String? imdbId;
  final int? year;
  final DateTime? updatedAt;
  final String? releaseLabel;
  final DateTime? releaseDate;
  final String? boxOffice;
  final int? metascore, rtScore;
  final String? imdbVotes, awards, production;
  final List<String> languages;
  final int? totalSeasons;
  final List<Genre> genres;
  final String? overview;
  final int? runtime;
  final String? status;
  final List<String> countries, variants;
  bool hasVariant(String variant) {
    final actual=[...streams,...seasons.expand((s)=>s.episodes).expand((e)=>e.streams)];
    if(actual.any((s)=>mediaHasVariant(s,variant)))return true;
    return variants.any((tag)=>mediaHasVariant({'variant':tag},variant));
  }
  static List<String> parseNames(dynamic raw) {
    final values=raw is List ? raw : raw is String ? raw.split(RegExp(r'[,،]')) : const [];
    return values.map((v)=>v is Map ? (v['name']??v['title']??'').toString().trim() : v.toString().trim()).where((v)=>v.isNotEmpty&&v.toLowerCase()!='n/a').toSet().toList();
  }
  final List<Map<String, dynamic>> streams;
  final List<MediaSeason> seasons;

  String get displayTitle => title ?? originalTitle ?? '';

  factory MediaTitle.fromJson(Map<String, dynamic> json) {
    final omdb = json['omdb'] is Map ? json['omdb'] as Map : const {};
    final imdb = _validRating(json['imdb_rating']) ?? _validRating(json['imdbRating']) ?? _validRating(omdb['imdbRating']);
    final genresRaw = json['genres']??json['genre']??omdb['Genre'];
    final genres = <Genre>[];
    if (genresRaw is List) {
      for (final g in genresRaw) {
        if (g is Map) {
          final genre=Genre.fromJson(Map<String, dynamic>.from(g));
          if(genre.name.trim().isNotEmpty)genres.add(genre);
        }else if(g is String&&_cleanText(g)!=null){genres.add(Genre(id:0,name:g.trim()));}
      }
    }else if(genresRaw is String){
      genres.addAll(parseNames(genresRaw).map((name)=>Genre(id:0,name:name)));
    }
    if(genres.isEmpty)genres.addAll(parseNames(omdb['Genre']).map((name)=>Genre(id:0,name:name)));
    final seasonsRaw = json['seasons'];
    final seasons = <MediaSeason>[];
    if (seasonsRaw is List) {
      for (final s in seasonsRaw) {
        if (s is Map) {
          seasons.add(MediaSeason.fromJson(Map<String, dynamic>.from(s)));
        }
      }
    }
    return MediaTitle(
      id: catalogueInt(json['id']),
      slug: json['slug']?.toString() ?? json['id']?.toString(),
      title: _cleanText(json['title'])??_cleanText(json['name'])??_cleanText(omdb['Title']),
      originalTitle: json['original_name']?.toString() ??
          json['original_title']?.toString() ??
          json['originalTitle']?.toString()??_cleanText(omdb['Title']),
      ageRating: (json['rated'] ?? json['age_rating'] ?? json['certification'] ?? (json['omdb'] is Map ? json['omdb']['Rated'] : null))?.toString(),
      type: _cleanText(json['type'])??_cleanText(json['media_type'])??_cleanText(omdb['Type']),
      posterUrl: _cleanText(json['poster_url'])??_cleanText(json['poster'])??_cleanText(json['image'])??catalogueArtwork(omdb['Poster']),
      backdropUrl: json['backdrop_url']?.toString() ??
          json['backdrop']?.toString() ??
          json['cover']?.toString(),
      imdbRating: imdb,
      imdbId: _cleanText(json['imdb_id']) ?? _cleanText(json['imdbID']) ?? _cleanText(omdb['imdbID']),
      logoUrl: catalogueArtwork(json['logo_url']??json['title_logo_url']),
      trailerUrl: _cleanText(json['trailer_url']) ?? _cleanText(json['trailerUrl']) ?? _cleanText(json['trailer']),
      rating: imdb ?? _validRating(json['score']) ?? _validRating(json['rating']) ?? _validRating(json['vote_average']),
      year: _parseYear(json['year']?.toString()) ?? _parseYear(omdb['Year']?.toString()) ??
          _parseYear(json['release_date']?.toString()) ?? _parseYear(json['first_air_date']?.toString()),
      updatedAt: latestCatalogueUpdate([json['updated_at'],json['updatedAt'],json['last_updated_at'],json['content_updated_at'],json['last_episode_at']]),
      genres: genres,
      releaseLabel:_cleanText(json['released'])??_cleanText(json['release_date'])??_cleanText(json['first_air_date'])??_cleanText(omdb['Released']),
      releaseDate:latestCatalogueUpdate([json['released'],json['release_date'],json['first_air_date']]),
      boxOffice:_cleanText(json['box_office'])??_cleanText(json['boxOffice'])??_cleanText(omdb['BoxOffice']),
      metascore:catalogueInt(json['metascore']??omdb['Metascore']),
      rtScore:catalogueInt(json['rt_score']??json['rtScore']),
      imdbVotes:_cleanText(json['imdb_votes'])??_cleanText(omdb['imdbVotes']),
      awards:_cleanText(json['awards'])??_cleanText(omdb['Awards']),
      production:_cleanText(json['production']),
      languages:parseNames(json['languages']??json['language']??omdb['Language']),
      totalSeasons:catalogueInt(json['total_seasons']??omdb['totalSeasons']),
      overview: _cleanText(json['synopsis'])??_cleanText(json['overview'])??_cleanText(json['description'])??_cleanText(omdb['Plot']),
      runtime: _minutes(json['runtime']) ?? _minutes(omdb['Runtime']),
      status: json['status']?.toString(),
      countries: parseNames(json['countries']??json['country']??(json['omdb'] is Map?json['omdb']['Country']:null)),
      variants: [...parseNames(json['variants']??json['variant']??json['audio_tag']),if(json['has_dub']==true||json['has_dubbed']==true)'dub',if(json['has_sub']==true||json['has_subtitle']==true)'sub'],
      streams: parseStreams(json['streams']),
      seasons: seasons,
    );
  }

  static String? _cleanText(dynamic v) {
    final text=v?.toString().trim();
    return text==null||text.isEmpty||text.toUpperCase()=='N/A'?null:text;
  }
  static int? _minutes(dynamic v) {
    final n=int.tryParse((v?.toString()??'').trim().split(' ').first);
    return n!=null&&n>0?n:null;
  }
  static double? _validRating(dynamic v) {
    final n=_parseDouble(v);
    return n!=null&&n.isFinite&&n>0&&n<=10?n:null;
  }
  static double? _parseDouble(dynamic v) {
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v);
    return null;
  }

  static int? _parseYear(String? s) {
    if (s == null || s.length < 4) return null;
    final y=int.tryParse(s.substring(0, 4));
    return y!=null&&y>=1800&&y<=2200?y:null;
  }

  static List<Map<String, dynamic>> parseStreams(dynamic raw) {
    final out = <Map<String, dynamic>>[];
    if (raw is List) {
      for (final e in raw) {
        if (e is Map) out.add(Map<String, dynamic>.from(e));
      }
    } else if (raw is Map) {
      for (final entry in raw.entries) {
        final variant = entry.key.toString();
        final v = entry.value;
        if (v is List) {
          for (final e in v) {
            if (e is Map) {
              final item = Map<String, dynamic>.from(e);
              item.putIfAbsent('variant', () => variant);
              item.putIfAbsent(
                'audio_tag',
                () => variant == 'dub' ? 'دوبله فارسی' : (variant == 'sub' ? 'زیرنویس' : variant),
              );
              out.add(item);
            }
          }
        }
      }
    }
    for(final item in out){
      final url=[item['url'],item['stream_url'],item['hls_url'],item['play_url']].map((v)=>v?.toString().trim()??'').firstWhere((v)=>v.isNotEmpty,orElse:()=>'');
      if(url.isNotEmpty)item['url']=url;
      if(isHlsMedia(item))item['downloadable']=false;
    }
    return out;
  }
}

DateTime? latestCatalogueUpdate(Iterable<dynamic> values){
  DateTime? latest;
  for(final value in values){
    if(value is! String)continue;
    final date=DateTime.tryParse(value.trim());
    if(date==null||date.year<1900||date.year>2200)continue;
    if(latest==null||date.isAfter(latest))latest=date;
  }
  return latest;
}

/// Newest actual updates first; preserve backend order for ties and missing dates.
List<MediaTitle> catalogueUpdatedFirst(Iterable<MediaTitle> source){
  final indexed=source.toList().asMap().entries.toList();
  indexed.sort((a,b){
    final x=a.value.updatedAt,y=b.value.updatedAt;
    if(x!=null&&y==null)return -1;
    if(x==null&&y!=null)return 1;
    final order=x!=null&&y!=null?y.compareTo(x):0;
    return order==0?a.key.compareTo(b.key):order;
  });
  return indexed.map((e)=>e.value).toList();
}
List<MediaTitle> recentlyUpdatedTitles(Iterable<MediaTitle> source,{int limit=20}){
  final unique=<String,MediaTitle>{};
  for(final title in catalogueUpdatedFirst(source)){
    final key=title.slug??title.id?.toString();
    if(key==null||key.isEmpty||title.updatedAt==null)continue;
    unique.putIfAbsent(key,()=>title);
  }
  return unique.values.take(limit).toList();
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

List<HomeSection> homeGenreSections(Iterable<MediaTitle> source){
  final groups=<String,Map<String,MediaTitle>>{};
  for(final title in catalogueUpdatedFirst(source)){
    final key=title.slug??title.id?.toString();
    if(key==null||key.isEmpty)continue;
    for(final genre in title.genres){
      final name=genre.name.trim();
      if(name.isEmpty)continue;
      groups.putIfAbsent(name,()=>{}).putIfAbsent(key,()=>title);
    }
  }
  return groups.entries.map((e)=>HomeSection(title:e.key,type:'genre',items:e.value.values.take(20).toList())).toList();
}
class HomeHeroBanner {
  const HomeHeroBanner({this.id, this.title, this.imageUrl, this.linkType = 'title', this.linkValue, this.linkUrl});
  final int? id;
  final String? title;
  final String? imageUrl;
  final String linkType;
  final String? linkValue;
  final String? linkUrl;

  factory HomeHeroBanner.fromJson(Map<String, dynamic> json) => HomeHeroBanner(
        id: int.tryParse(json['id']?.toString() ?? ''),
        title: json['title']?.toString(),
        imageUrl: (json['image_url'] ?? json['imageUrl'])?.toString(),
        linkType: (json['link_type'] ?? json['linkType'] ?? 'title').toString(),
        linkValue: (json['link_value'] ?? json['linkValue'])?.toString(),
        linkUrl: (json['link_url'] ?? json['linkUrl'])?.toString(),
      );
}

class HomeFeed {
  HomeFeed({this.banners = const [], this.sections = const [], this.heroBanners = const [], this.raw});
  final List<MediaTitle> banners;
  final List<HomeSection> sections;
  final List<HomeHeroBanner> heroBanners;
  final Map<String, dynamic>? raw;

  static const Map<String, String> _knownSectionTitles = {
    'movies': 'جدیدترین فیلم‌ها',
    'series': 'جدیدترین سریال‌ها',
    'latest_movies':'جدیدترین فیلم‌ها',
    'latest_series':'جدیدترین سریال‌ها',
    'dubbed': 'دوبله فارسی',
    'subtitled': 'زیرنویس فارسی',
    'top_rated': 'برترین‌ها',
  };

  factory HomeFeed.fromJson(dynamic json) {
    final root = json is Map<String, dynamic>
        ? json
        : (json is Map ? Map<String, dynamic>.from(json) : <String, dynamic>{});
    final map = root['data'] is Map ? Map<String, dynamic>.from(root['data'] as Map) : root;

    final bannersRaw = map['banners'] ?? map['spotlights'] ?? map['slider'] ?? map['featured'];
    final banners = <MediaTitle>[];
    if (bannersRaw is List) {
      for (final b in bannersRaw) {
        if (b is Map) banners.add(MediaTitle.fromJson(Map<String, dynamic>.from(b)));
      }
    }
    if (banners.isEmpty && map['spotlight'] is Map) {
      banners.add(MediaTitle.fromJson(Map<String, dynamic>.from(map['spotlight'] as Map)));
    }

    final heroBanners = <HomeHeroBanner>[];
    final heroRaw = map['hero_banners'] ?? map['heroBanners'];
    if (heroRaw is List) {
      for (final b in heroRaw) {
        if (b is Map) {
          final banner = HomeHeroBanner.fromJson(Map<String, dynamic>.from(b));
          if ((banner.imageUrl ?? '').trim().isNotEmpty) heroBanners.add(banner);
        }
      }
    }

    final sectionsRaw = map['sections'] ?? map['rows'];
    final sections = <HomeSection>[];
    if (sectionsRaw is List) {
      for (final s in sectionsRaw) {
        if (s is Map) sections.add(HomeSection.fromJson(Map<String, dynamic>.from(s)));
      }
    }

    // If API returns top-level lists keyed by category (e.g. movies, series, dubbed, subtitled, top_rated)
    if (sections.isEmpty) {
      for (final entry in map.entries) {
        if (const ['genres','latest_episodes','banners','hero_banners','slider','featured','spotlight'].contains(entry.key)) continue;
        if (entry.value is List) {
          final items = <MediaTitle>[];
          for (final it in entry.value as List) {
            if (it is Map) items.add(MediaTitle.fromJson(Map<String, dynamic>.from(it)));
          }
          if (items.isNotEmpty) {
            final sectionTitle = _knownSectionTitles[entry.key] ?? entry.key;
            sections.add(HomeSection(title: sectionTitle, type: entry.key, items: items));
          }
        }
      }
    }
    return HomeFeed(banners: banners, sections: sections, heroBanners: heroBanners, raw: map);
  }
}

class AppConfig {
  AppConfig({
    this.forceUpdate = false,
    this.maintenance = false,
    this.minVersion,
    this.latestVersion,
    this.message,
    this.apkUrl,
    this.tvApkUrl,
    this.apiBaseUrl,
    this.supportUrl,this.privacyUrl,this.termsUrl,this.requestUrl,this.reportUrl,this.deleteAccountUrl,this.updateUrl,
    this.bazaarUrl,this.myketUrl,
  });
  final bool forceUpdate;
  final bool maintenance;
  final String? minVersion;
  final String? latestVersion;
  final String? message;
  final String? apkUrl;
  final String? tvApkUrl;
  final String? apiBaseUrl;
  final String? supportUrl,privacyUrl,termsUrl,requestUrl,reportUrl,deleteAccountUrl,updateUrl,bazaarUrl,myketUrl;

  factory AppConfig.fromJson(Map<String, dynamic> json) => AppConfig(
        forceUpdate: json['force_update'] == true || json['forceUpdate'] == true,
        maintenance: json['maintenance'] == true,
        minVersion: json['min_version']?.toString() ?? json['minVersion']?.toString(),
        latestVersion: json['latest_version']?.toString() ?? json['latestVersion']?.toString(),
        message: json['message']?.toString(),
        apkUrl: json['apk_url']?.toString() ?? json['apkUrl']?.toString(),
        tvApkUrl: json['tv_apk_url']?.toString() ?? json['tvApkUrl']?.toString(),
        apiBaseUrl: json['api_base_url']?.toString() ?? json['apiBaseUrl']?.toString(),
        supportUrl: json['support_url']?.toString(),
        privacyUrl: json['privacy_url']?.toString(),
        termsUrl: json['terms_url']?.toString(),
        requestUrl: json['request_url']?.toString(),
        reportUrl: json['report_url']?.toString(),
        deleteAccountUrl: json['delete_account_url']?.toString(),
        updateUrl: json['update_url']?.toString(),
        bazaarUrl: json['bazaar_url']?.toString() ?? json['bazaarUrl']?.toString(),
        myketUrl: json['myket_url']?.toString() ?? json['myketUrl']?.toString(),
      );
}

/// True when [current] is older than [minimum]. Both look like 3.0.0.
bool appVersionIsOlder(String current, String minimum) {
  List<int> parts(String value) => value
      .split('.')
      .map((part) => int.tryParse(part.split(RegExp(r'[^0-9]')).firstWhere((d) => d.isNotEmpty, orElse: () => '0')) ?? 0)
      .toList();
  final a = parts(current);
  final b = parts(minimum);
  for (var i = 0; i < 3; i++) {
    final x = i < a.length ? a[i] : 0;
    final y = i < b.length ? b[i] : 0;
    if (x != y) return x < y;
  }
  return false;
}

class PaginatedTitles {
  PaginatedTitles({this.items = const [], this.nextPageUrl, this.page,this.total,this.lastPage});
  final List<MediaTitle> items;
  final String? nextPageUrl;
  final int? page,total,lastPage;

  factory PaginatedTitles.fromJson(dynamic json) {
    final root=json is Map?Map<String,dynamic>.from(json):<String,dynamic>{};
    final map=root['data'] is Map?Map<String,dynamic>.from(root['data'] as Map):root;
    final itemsRaw=json is List?json:map['data']??map['items']??map['titles']??map['results'];
    final items=<MediaTitle>[];
    if(itemsRaw is List){
      for(final it in itemsRaw.whereType<Map>()){
        try{items.add(MediaTitle.fromJson(Map<String,dynamic>.from(it)));}catch(_){}
      }
    }
    final meta=map['meta'] is Map?map['meta'] as Map:root['meta'] is Map?root['meta'] as Map:const {};
    final links=map['links'] is Map?map['links'] as Map:root['links'] is Map?root['links'] as Map:const {};
    final rawNext=map['next_page_url']??map['nextPageUrl']??map['next']??links['next']??root['next_page_url'];
    return PaginatedTitles(
      items:items,
      nextPageUrl:rawNext is String&&rawNext.trim().isNotEmpty?rawNext:null,
      page:catalogueInt(meta['current_page']??map['current_page']??map['page']),
      total:catalogueInt(meta['total']??map['total']),
      lastPage:catalogueInt(meta['last_page']??map['last_page']),
    );
  }
}

