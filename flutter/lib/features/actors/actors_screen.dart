import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/api/api_client.dart';
import '../../core/di/injection_container.dart';
import '../../core/models/filmcase_models.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/filmcase_ui.dart';

class ActorsScreen extends StatefulWidget {
  const ActorsScreen({super.key});

  @override
  State<ActorsScreen> createState() => _ActorsScreenState();
}

class _ActorsScreenState extends State<ActorsScreen> {
  final _api = sl<ApiClient>();
  List<Map<String, dynamic>> _actors = const [];
  bool _loading = true;
  bool _failed = false;
  Set<String> _followed = {};
  final _search = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _loadFollowed();
    _load();
  }

  Future<void> _loadFollowed() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) setState(() => _followed = (prefs.getStringList('filmcase_followed_actors') ?? const []).toSet());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final resp = await _api.getRaw('/actors', queryParams: {'limit': '60'});
      if (!resp.isSuccessful) throw StateError('actors');
      final decoded = jsonDecode(resp.rawBody);
      final raw = decoded is Map && decoded['data'] is List ? decoded['data'] as List : const [];
      if (!mounted) return;
      setState(() {
        _actors = raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() {
        _failed = true;
        _loading = false;
      });
    }
  }

  Future<void> _toggleFollow(String name) async {
    final prefs = await SharedPreferences.getInstance();
    final list = List<String>.from(prefs.getStringList('filmcase_followed_actors') ?? const []);
    if (list.contains(name)) {
      list.remove(name);
    } else {
      list.add(name);
    }
    await prefs.setStringList('filmcase_followed_actors', list);
    if (mounted) setState(() => _followed = list.toSet());
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> get _visible => _actors.where((a) {
    final name = (a['name'] ?? '').toString();
    return _query.trim().isEmpty || name.toLowerCase().contains(_query.trim().toLowerCase());
  }).toList();

  @override
  Widget build(BuildContext context) {
    final visible = _visible;
    return Scaffold(
      appBar: AppBar(title: const Text('بازیگران')),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextField(
            controller: _search,
            onChanged: (v) => setState(() => _query = v),
            decoration: const InputDecoration(
              hintText: 'جستجوی بازیگر',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
          ),
        ),
        Expanded(child: _loading
          ? const FilmcaseLoading()
          : _failed
              ? FilmcaseRetry(onRetry: _load)
              : visible.isEmpty
                  ? const FilmcaseEmpty(icon: Icons.person_search_outlined, title: 'بازیگری یافت نشد')
                  : GridView.builder(
                      padding: const EdgeInsets.all(16),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: 0.78, crossAxisSpacing: 12, mainAxisSpacing: 12),
                      itemCount: visible.length,
                      itemBuilder: (context, i) {
                        final a = visible[i];
                        final name = (a['name'] ?? '').toString();
                        final photo = (a['photo_url'] ?? '').toString();
                        final count = a['title_count'] ?? 0;
                        final followed = _followed.contains(name);
                        return Card(
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () => context.push('/actors/${Uri.encodeComponent(name)}'),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                              Expanded(
                                child: photo.isNotEmpty
                                    ? CachedNetworkImage(imageUrl: photo, fit: BoxFit.cover, errorWidget: (_, __, ___) => const ColoredBox(color: AppColors.surface, child: Icon(Icons.person_outline, size: 48)))
                                    : const ColoredBox(color: AppColors.surface, child: Icon(Icons.person_outline, size: 48)),
                              ),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
                                child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
                              ),
                              if ((a['bio'] ?? '').toString().trim().isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(10, 0, 10, 4),
                                  child: Text((a['bio'] ?? '').toString(), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 11, height: 1.4)),
                                ),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
                                child: Row(children: [
                                  Text('$count عنوان', style: const TextStyle(color: AppColors.muted, fontSize: 11)),
                                  const Spacer(),
                                  IconButton(
                                    tooltip: followed ? 'لغو فالو' : 'فالو',
                                    iconSize: 20,
                                    onPressed: () => _toggleFollow(name),
                                    icon: Icon(followed ? Icons.favorite : Icons.favorite_border, color: followed ? AppColors.primary : AppColors.muted),
                                  ),
                                ]),
                              ),
                            ]),
                          ),
                        );
                      },
                    ),
        ),
      ]),
    );
  }
}

class ActorTitlesScreen extends StatefulWidget {
  const ActorTitlesScreen({super.key, required this.actorName});
  final String actorName;

  @override
  State<ActorTitlesScreen> createState() => _ActorTitlesScreenState();
}

class _ActorTitlesScreenState extends State<ActorTitlesScreen> {
  final _api = sl<ApiClient>();
  List<MediaTitle> _titles = const [];
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final resp = await _api.getRaw('/actors/${Uri.encodeComponent(widget.actorName)}/titles');
      if (!resp.isSuccessful) throw StateError('actor titles');
      final decoded = jsonDecode(resp.rawBody);
      final raw = decoded is Map && decoded['data'] is List ? decoded['data'] as List : const [];
      if (!mounted) return;
      setState(() {
        _titles = raw.whereType<Map>().map((e) => MediaTitle.fromJson(Map<String, dynamic>.from(e))).toList();
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() {
        _failed = true;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.actorName)),
      body: _loading
          ? const FilmcaseLoading()
          : _failed
              ? FilmcaseRetry(onRetry: _load)
              : _titles.isEmpty
                  ? const FilmcaseEmpty(icon: Icons.movie_outlined, title: 'عنوانی یافت نشد')
                  : GridView.builder(
                      padding: const EdgeInsets.all(16),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: 0.54, crossAxisSpacing: 12, mainAxisSpacing: 18),
                      itemCount: _titles.length,
                      itemBuilder: (context, i) {
                        final t = _titles[i];
                        final key = t.slug ?? t.id?.toString() ?? '';
                        return InkWell(
                          onTap: key.isEmpty ? null : () => context.push('/detail/${Uri.encodeComponent(key)}'),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                            Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(12), child: CachedNetworkImage(imageUrl: t.posterUrl ?? '', fit: BoxFit.cover, errorWidget: (_, __, ___) => const ColoredBox(color: AppColors.surface, child: Icon(Icons.movie_outlined))))),
                            const SizedBox(height: 6),
                            Text(t.displayTitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                          ]),
                        );
                      },
                    ),
    );
  }
}
