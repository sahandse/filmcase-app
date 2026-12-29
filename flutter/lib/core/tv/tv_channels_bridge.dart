import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

import '../models/filmcase_models.dart';

class TvChannelsBridge {
  static const MethodChannel _channel = MethodChannel('filmcase/tv_channels');

  static void sync({
    required List<MediaTitle> featured,
    required List<HomeSection> sections,
  }) {
    if (!Platform.isAndroid) return;
    final featuredPayload = _encodeItems(featured.take(15));
    final latestItems = <MediaTitle>[];
    final seen = <String>{};
    for (final section in sections) {
      for (final item in section.items) {
        final slug = item.slug?.trim() ?? '';
        if (slug.isEmpty || !seen.add(slug)) continue;
        latestItems.add(item);
        if (latestItems.length >= 20) break;
      }
      if (latestItems.length >= 20) break;
    }
    final latestPayload = _encodeItems(latestItems);
    if (featuredPayload.isEmpty && latestPayload.isEmpty) return;

    unawaited(_invoke(featuredPayload, latestPayload));
  }

  static List<Map<String, dynamic>> _encodeItems(Iterable<MediaTitle> items) {
    final out = <Map<String, dynamic>>[];
    for (final t in items) {
      final slug = t.slug?.trim() ?? '';
      final image = (t.backdropUrl?.isNotEmpty == true ? t.backdropUrl : t.posterUrl)?.trim() ?? '';
      if (slug.isEmpty || image.isEmpty) continue;
      out.add({
        'slug': slug,
        'title': t.displayTitle,
        'image': image,
        'type': t.type ?? 'movie',
        'description': t.overview?.trim() ?? '',
      });
    }
    return out;
  }

  static Future<void> _invoke(
    List<Map<String, dynamic>> featured,
    List<Map<String, dynamic>> latest,
  ) async {
    try {
      await _channel.invokeMethod('syncChannels', {
        'featured': featured,
        'latest': latest,
      });
    } catch (_) {}
  }
}
