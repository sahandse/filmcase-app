import 'media_source.dart';

class EpisodeItem {
  final int id;
  final int season;
  final int episode;
  final String title;
  final String titleFa;
  final String? poster;
  final String? backdrop;
  final String? plotFa;
  final String? runtime;
  final List<MediaVersion> versions;

  EpisodeItem({
    required this.id,
    required this.season,
    required this.episode,
    required this.title,
    required this.titleFa,
    this.poster,
    this.backdrop,
    this.plotFa,
    this.runtime,
    this.versions = const [],
  });

  String get displayName => titleFa.isNotEmpty ? titleFa : title;

  factory EpisodeItem.fromJson(Map<String, dynamic> json) {
    return EpisodeItem(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      season: json['season'] is int ? json['season'] : int.tryParse(json['season']?.toString() ?? '1') ?? 1,
      episode: json['episode'] is int ? json['episode'] : int.tryParse(json['episode']?.toString() ?? '1') ?? 1,
      title: json['title']?.toString() ?? '',
      titleFa: json['title_fa']?.toString() ?? '',
      poster: json['poster']?.toString(),
      backdrop: json['backdrop']?.toString(),
      plotFa: json['plot_fa']?.toString(),
      runtime: json['omdb']?['Runtime']?.toString() ?? json['runtime']?.toString(),
    );
  }
}
