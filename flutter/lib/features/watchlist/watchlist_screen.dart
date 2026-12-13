import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../core/api/api_client.dart';
import '../../core/di/service_locator.dart';
import '../../core/models/filmcase_models.dart';
import '../../core/theme/app_theme.dart';
import '../../core/family/family_mode.dart';
import '../auth/auth_repository.dart';
import 'watchlist_api.dart';

class WatchlistScreen extends StatefulWidget {
  const WatchlistScreen({super.key});
  @override
  State<WatchlistScreen> createState() => _WatchlistScreenState();
}

class _WatchlistScreenState extends State<WatchlistScreen> {
  List<String> _keys = [];
  bool _loading = true;
  bool _signedIn = false;
  final Map<String, Future<MediaTitle?>> _cache = {};
  @override
  void initState() {
    super.initState();
    _load();
  }
  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final signedIn = await sl<AuthRepository>().isLoggedIn();
    final local = prefs.getStringList('filmcase_saved_titles') ?? [];
    // Show the device list at once, then bring the account list in.
    if (!mounted) return;
    setState(() {
      _signedIn = signedIn;
      _keys = local;
      _cache.removeWhere((key, _) => !local.contains(key));
      _loading = false;
    });
    if (!signedIn) return;
    final merged = await WatchlistApi().merge(local);
    if (merged == null || merged.toSet().length == local.toSet().length) return;
    await prefs.setStringList('filmcase_saved_titles', merged);
    if (!mounted) return;
    setState(() {
      _keys = merged;
      _cache.removeWhere((key, _) => !merged.contains(key));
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
    await WatchlistApi().remove(key);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final list = _keys.isEmpty
        ? const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.bookmarks_outlined, color: AppColors.muted, size: 64),
            SizedBox(height: 12),
            Text('لیست تماشای شما خالی است'),
            SizedBox(height: 8),
            Text('از صفحه هر عنوان، نشانک را بزنید.', style: TextStyle(fontSize: 12, color: AppColors.muted)),
          ]))
        : ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _keys.length,
            itemBuilder: (_, i) {
              final key = _keys[i];
              return FutureBuilder<MediaTitle?>(
                future: _cache.putIfAbsent(key, () => _title(key)),
                builder: (context, snapshot) {
                  final t = snapshot.data;
                  if (FamilyMode.enabled.value) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(12),
                        leading: t?.posterUrl == null
                            ? const Icon(Icons.bookmark_border)
                            : CachedNetworkImage(imageUrl: t!.posterUrl!, memCacheWidth: 240, maxWidthDiskCache: 360, width: 54, height: 80, fit: BoxFit.cover, errorWidget: (_, __, ___) => const Icon(Icons.movie)),
                        title: Text(t?.displayTitle ?? (snapshot.connectionState == ConnectionState.waiting ? 'در حال دریافت اطلاعات' : 'عنوان در دسترس نیست'), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: t == null ? null : Text([if (t.year != null) t.year.toString(), if (t.rating != null) '★ ' + t.rating.toString()].join(' • ')),
                        onTap: () async {
                          await context.push('/detail/${Uri.encodeComponent(key)}');
                          if (mounted) await _load();
                        },
                        trailing: IconButton(tooltip: 'حذف', icon: const Icon(Icons.close), onPressed: () => _remove(key)),
                      ),
                    ),
                  );
                },
              );
            },
          );

    return Scaffold(
      appBar: AppBar(title: const Text('لیست تماشا'), actions: [IconButton(tooltip: 'بروزرسانی', icon: const Icon(Icons.refresh), onPressed: () { _cache.clear(); _load(); })]),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(children: [
              if (_signedIn)
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Row(children: [
                    Icon(Icons.cloud_done_outlined, size: 16, color: AppColors.primary),
                    SizedBox(width: 6),
                    Expanded(child: Text('این لیست با حساب شما همگام است.', style: TextStyle(fontSize: 12, color: AppColors.muted))),
                  ]),
                ),
              Expanded(child: list),
            ]),
    );
  }
}
