import '../../core/models/filmcase_models.dart';

bool canUsePlaybackSource(Map<String, dynamic> source) =>
    catalogueStreamUrl(source) != null &&
    source['playable'] != false &&
    source['access_mode']?.toString().trim().toLowerCase() != 'paid';

/// User's explicit source wins for the detailed links list. Ordinary Play starts
/// immediately, preferring adaptive HLS over a fixed file.
Map<String, dynamic>? preferredPlaybackSource(
  Iterable<Map<String, dynamic>> sources, {
  Map<String, dynamic>? explicit,
  String? preferredFixedQuality,
}) {
  final playable = sources.where(canUsePlaybackSource).toList();
  if (playable.isEmpty) return null;
  if (explicit != null) {
    final wanted = catalogueStreamUrl(explicit);
    for (final source in playable) {
      if (catalogueStreamUrl(source) == wanted) return source;
    }
  }
  for (final source in playable) {
    if (isHlsMedia(source)) return source;
  }
  if (preferredFixedQuality != null && preferredFixedQuality != 'ask') {
    for (final source in playable) {
      final label = mediaQualityLabel(source).toLowerCase();
      if (label.contains(preferredFixedQuality) ||
          (preferredFixedQuality == '2160' && label.contains('4k'))) return source;
    }
  }
  return playable.first;
}

String? playbackAudioVersion(Map<String, dynamic> source) {
  final raw = (source['audio_tag'] ?? source['language'] ?? source['variant'])
      ?.toString().trim();
  if (raw == null || raw.isEmpty ||
      const {'hls', 'm3u8', 'sub', 'subtitle', 'original', 'n/a'}.contains(raw.toLowerCase()) ||
      raw.contains('زیرنویس')) return null;
  if (raw.toLowerCase() == 'dub') return 'دوبله فارسی';
  return raw;
}
