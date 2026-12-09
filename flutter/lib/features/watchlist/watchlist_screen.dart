import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../core/api/api_client.dart';
import '../../core/di/service_locator.dart';
import '../../core/models/filmcase_models.dart';

class WatchlistScreen extends StatefulWidget {
  const WatchlistScreen({super.key});
  @override
  State<WatchlistScreen> createState() => _WatchlistScreenState();
}

class _WatchlistScreenState extends State<WatchlistScreen> {
  List<String> _keys = [];
  bool _loading = true;
  final Map<String, Future<MediaTitle?>> _cache = {};
  @override
  void initState() {
    super.initState();
    _load();
  }
  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _keys = prefs.getStringList('filmcase_saved_titles') ?? [];
      _loading = false;
    });
  }
  Future<MediaTitle?> _title(String key) async {
    try {
      final result = await sl<ApiClient>().getRaw('/titles/${Uri.encodeComponent(key)}');
      if (!result.isSuccessful) return null;
      final decoded = jsonDecode(result.rawBody);
      if (decoded is! Map) return null;
      final data = decoded['data'] is Map ? decoded['data'] as Map : decoded;
      final item = data['title'] is Map ? data['title'] as Map : data;
      return MediaTitle.fromJson(Map<String, dynamic>.from(item));
    } catch (_) {
      return null;
    }
  }
  Future<void> _remove(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getStringList('filmcase_saved_titles') ?? [];
    keys.remove(key);
    await prefs.setStringList('filmcase_saved_titles', keys);
    await _load();
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('لیست تماشا')),
    body: _loading ? const Center(child: CircularProgressIndicator()) : _keys.isEmpty
      ? const Center(child: Text('لیست تماشای شما خالی است'))
      : ListView.builder(padding: const EdgeInsets.all(16), itemCount: _keys.length, itemBuilder: (_, i) {
        final key = _keys[i];
        return FutureBuilder<MediaTitle?>(future: _cache.putIfAbsent(key, () => _title(key)), builder: (context, snapshot) {
          final t = snapshot.data;
          return ListTile(
            leading: t?.posterUrl == null ? const Icon(Icons.bookmark_border) : CachedNetworkImage(imageUrl: t!.posterUrl!, memCacheWidth: 240, maxWidthDiskCache: 360, width: 42, height: 62, fit: BoxFit.cover, errorWidget: (_, __, ___) => const Icon(Icons.movie)),
            title: Text(t?.displayTitle ?? key),
            onTap: () async { await context.push('/detail/${Uri.encodeComponent(key)}'); if (mounted) await _load(); },
            trailing: IconButton(tooltip: 'حذف', icon: const Icon(Icons.close), onPressed: () => _remove(key)),
          );
        });
      }),
  );
}
