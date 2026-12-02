import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/api_service.dart';
import 'detail_screen.dart';

/// Every section reads the same central endpoints used by the website.
class FreshScreen extends StatefulWidget {
  final ApiService? api;
  const FreshScreen({super.key, this.api});
  @override
  State<FreshScreen> createState() => _FreshScreenState();
}
class _FreshScreenState extends State<FreshScreen> {
  late final ApiService _api = widget.api ?? ApiService();
  static const _routes = ['catalog', 'catalog', 'calendar', 'calendar', 'news', 'boxoffice'];
  static const _labels = ['آخرین آثار', 'قسمت‌های جدید', 'تقویم انتشار', 'به‌زودی', 'اخبار سینما', 'گیشه'];
  final Map<int, List<Map<String, dynamic>>> _cache = {};
  int _tab = 0, _generation = 0;
  bool _loading = true, _failed = false;
  List<Map<String, dynamic>> _items = [];
  @override
  void initState() { super.initState(); _load(); }
  @override
  void dispose() { _generation++; if (widget.api == null) _api.close(); super.dispose(); }
  Future<void> _load({bool refresh = false}) async {
    final tab = _tab;
    final generation = ++_generation;
    if (!refresh && _cache.containsKey(tab)) {
      setState(() { _items = _cache[tab]!; _loading = false; _failed = false; });
      return;
    }
    setState(() { _loading = true; _failed = false; });
    try {
      final data = await _api.getPublicFeed(_routes[tab], tab == 1 ? {'kind': 'episode', 'sort': 'updated'} : const {});
      if (data['ok'] == false) throw const FormatException('Feed unavailable');
      final rows = <Map<String, dynamic>>[];
      if (tab == 2 || tab == 3) {
        for (final group in data['groups'] as List? ?? []) {
          if (group is! Map) continue;
          for (final movie in group['movies'] as List? ?? []) {
            if (movie is Map<String, dynamic>) rows.add({...movie, 'date': group['date']});
          }
        }
      } else {
        for (final item in data['items'] as List? ?? []) {
          if (item is Map<String, dynamic>) rows.add(item);
        }
      }
      if (!mounted || generation != _generation) return;
      setState(() { _cache[tab] = rows; _items = rows; _loading = false; });
    } catch (_) {
      if (mounted && generation == _generation) setState(() { _failed = true; _loading = false; });
    }
  }
  Future<void> _open(Map<String, dynamic> item) async {
    final id = int.tryParse('${item['local_id'] ?? (_tab < 2 ? item['id'] : null)}');
    if (id != null && id > 0) {
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => DetailScreen(titleId: id)));
      return;
    }
    final uri = Uri.tryParse('${item['link'] ?? ''}');
    if (uri == null || uri.scheme != 'https' || !uri.hasAuthority) return;
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) throw StateError('Unavailable');
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('امکان باز کردن منبع وجود ندارد.')));
    }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('تازه‌های فیلم کیس')),
    body: Column(children: [
      SingleChildScrollView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(children: List.generate(_labels.length, (index) => Padding(
          padding: const EdgeInsetsDirectional.only(end: 8),
          child: ChoiceChip(label: Text(_labels[index]), selected: _tab == index,
            onSelected: (_) { if (_tab != index) { _tab = index; _load(); } }),
        )))),
      Expanded(child: _loading ? const Center(child: CircularProgressIndicator())
        : _failed ? Center(child: FilledButton.icon(onPressed: () => _load(refresh: true),
            icon: const Icon(Icons.refresh), label: const Text('دریافت ناموفق؛ تلاش دوباره')))
        : RefreshIndicator(onRefresh: () => _load(refresh: true),
            child: _items.isEmpty ? ListView(physics: const AlwaysScrollableScrollPhysics(),
              children: const [SizedBox(height: 100), Icon(Icons.movie_filter_outlined, size: 48),
                Padding(padding: EdgeInsets.all(24), child: Text('اطلاعاتی برای نمایش موجود نیست.', textAlign: TextAlign.center))])
            : ListView.separated(padding: const EdgeInsets.all(16), itemCount: _items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12), itemBuilder: (context, index) {
                final item = _items[index];
                final title = (item['title_fa'] as String?)?.isNotEmpty == true ? item['title_fa'] : item['title'];
                final image = item['poster'] ?? item['image'];
                final navigable = int.tryParse('${item['local_id'] ?? (_tab < 2 ? item['id'] : null)}') != null || item['link'] != null;
                final facts = [item['date'], item['source'], item['year'],
                  if (item['weekend_gross'] != null) 'فروش هفته: ${item['weekend_gross']}',
                  if (item['total_gross'] != null) 'فروش کل: ${item['total_gross']}']
                    .where((v) => v != null && '$v'.isNotEmpty).join(' • ');
                return Card(child: ListTile(contentPadding: const EdgeInsets.all(12),
                  onTap: navigable ? () => _open(item) : null,
                  leading: image is String && image.isNotEmpty ? ClipRRect(borderRadius: BorderRadius.circular(8),
                    child: CachedNetworkImage(imageUrl: image, width: 52, height: 72, fit: BoxFit.cover,
                      memCacheWidth: 156, errorWidget: (_, __, ___) => const Icon(Icons.movie_outlined))) : null,
                  title: Text('${title ?? ''}', maxLines: 3, overflow: TextOverflow.ellipsis),
                  subtitle: facts.isEmpty ? null : Text(facts, maxLines: 4, overflow: TextOverflow.ellipsis),
                  trailing: navigable ? const Icon(Icons.chevron_left) : null));
              }))),
    ]),
  );
}
