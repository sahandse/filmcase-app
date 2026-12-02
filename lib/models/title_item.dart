import 'episode_item.dart';
import 'media_source.dart';

class TitleItem {
  final int id;
  final Map<String, dynamic> omdb;
  final String? rated;
  final String kind; // 'movie' or 'series'
  final String title;
  final String titleFa;
  final String year;
  final String? poster;
  final String? backdrop;
  final String? plotFa;
  final String? plot;
  final String? genre;
  final double rating;
  final String? runtime;
  final bool hasDubbed;
  final bool hasSubtitled;
  final bool isFree;
  final List<EpisodeItem> episodes;
  final Map<String, List<MediaVersion>> groups;

  TitleItem({
    required this.id,
    this.omdb = const {},
    this.rated,
    required this.kind,
    required this.title,
    required this.titleFa,
    required this.year,
    this.poster,
    this.backdrop,
    this.plotFa,
    this.plot,
    this.genre,
    this.rating = 0.0,
    this.runtime,
    this.hasDubbed = false,
    this.hasSubtitled = false,
    this.isFree = true,
    this.episodes = const [],
    this.groups = const {},
  });

  String get displayName => titleFa.isNotEmpty ? titleFa : title;
  bool get isSeries => kind == 'series';

  factory TitleItem.fromJson(Map<String, dynamic> json) {
    final availability = json['availability'] as Map<String, dynamic>? ?? {};

    var ratingVal = 0.0;
    if (json['rating'] != null) {
      if (json['rating'] is num) {
        ratingVal = (json['rating'] as num).toDouble();
      } else {
        ratingVal = double.tryParse(json['rating'].toString()) ?? 0.0;
      }
    }

    final epList = (json['episodes'] as List<dynamic>?)
            ?.map((e) => EpisodeItem.fromJson(e as Map<String, dynamic>))
            .toList() ??
        [];

    final groupsMap = <String, List<MediaVersion>>{};
    if (json['groups'] is Map<String, dynamic>) {
      final grp = json['groups'] as Map<String, dynamic>;
      grp.forEach((key, val) {
        if (val is List) {
          groupsMap[key] = val
              .map((v) => MediaVersion.fromJson(v as Map<String, dynamic>))
              .toList();
        }
      });
    }

    return TitleItem(
      omdb: json['omdb'] is Map<String, dynamic> ? json['omdb'] : const {},
      rated: json['rated']?.toString(),
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      kind: json['kind']?.toString() ?? 'movie',
      title: json['title']?.toString() ?? '',
      titleFa: json['title_fa']?.toString() ?? '',
      year: json['year']?.toString() ?? '',
      poster: json['poster']?.toString(),
      backdrop: json['backdrop']?.toString(),
      plotFa: json['plot_fa']?.toString(),
      plot: json['plot']?.toString(),
      genre: json['genre']?.toString(),
      rating: ratingVal,
      runtime: json['runtime']?.toString(),
      hasDubbed: availability['dubbed'] == true,
      hasSubtitled: availability['subtitled'] == true,
      isFree: availability['free'] == true,
      episodes: epList,
      groups: groupsMap,
    );
  }
}
