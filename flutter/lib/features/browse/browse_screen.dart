import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_constants.dart';
import '../../core/di/service_locator.dart';
import '../../core/models/filmcase_models.dart';
import '../../core/theme/app_theme.dart';

class BrowseScreen extends StatefulWidget {
  const BrowseScreen({super.key, required this.type});
  final String type; // movie | series
  @override
  State<BrowseScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends State<BrowseScreen> {
  late final ApiClient _api = sl<ApiClient>();
  List<MediaTitle> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final path = widget.type == 'movie'
          ? ApiConstants.endpointMovies
          : ApiConstants.endpointSeries;
      final resp = await _api.getRaw(path);
      if (!resp.isSuccessful) {
        setState(() {
          _error = resp.errorMessage;
          _loading = false;
        });
        return;
      }
      final decoded = resp.rawBody.isEmpty ? null : jsonDecode(resp.rawBody);
      final feed = PaginatedTitles.fromJson(decoded);
      setState(() {
        _items = feed.items;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.type == 'movie' ? 'فیلم‌ها' : 'سریال‌ها')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.type == 'movie' ? 'فیلم‌ها' : 'سریال‌ها')),
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: _load, child: const Text('تلاش مجدد')),
          ]),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(widget.type == 'movie' ? 'فیلم‌ها' : 'سریال‌ها')),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          childAspectRatio: 0.60,
          crossAxisSpacing: 10,
          mainAxisSpacing: 14,
        ),
        itemCount: _items.length,
        itemBuilder: (_, i) {
          final t = _items[i];
          return GestureDetector(
            onTap: () {
              if (t.slug != null) {
                context.push('/detail/${t.slug}');
              }
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: CachedNetworkImage(
                      imageUrl: t.posterUrl ?? '',
                      fit: BoxFit.cover,
                      width: double.infinity,
                      errorWidget: (_, __, ___) => Container(color: AppColors.surface),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  t.displayTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
