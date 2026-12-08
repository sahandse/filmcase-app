import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_constants.dart';
import '../../core/di/service_locator.dart';
import '../../core/models/filmcase_models.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final ApiClient _api = sl<ApiClient>();
  HomeFeed? _feed;
  String? _error;
  bool _loading = true;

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
      final resp = await _api.getRaw(ApiConstants.endpointHome);
      if (!resp.isSuccessful) {
        setState(() {
          _error = resp.errorMessage;
          _loading = false;
        });
        return;
      }
      final decoded = resp.rawBody.isEmpty ? null : _safeDecode(resp.rawBody);
      setState(() {
        _feed = HomeFeed.fromJson(decoded);
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  dynamic _safeDecode(String s) {
    try {
      if (s.startsWith('{') || s.startsWith('[')) {
        return jsonDecode(s);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_error != null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              ElevatedButton(onPressed: _load, child: const Text('تلاش مجدد')),
            ],
          ),
        ),
      );
    }
    final feed = _feed;
    if (feed == null || (feed.banners.isEmpty && feed.sections.isEmpty)) {
      return const Scaffold(body: Center(child: Text('داده‌ای یافت نشد')));
    }
    return Scaffold(
      appBar: AppBar(title: const Text('FilmCase')),
      body: ListView(
        children: [
          if (feed.banners.isNotEmpty) _BannerRow(items: feed.banners),
          for (final s in feed.sections) _Section(title: s.title, items: s.items),
        ],
      ),
    );
  }
}

class _BannerRow extends StatelessWidget {
  const _BannerRow({required this.items});
  final List<MediaTitle> items;
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 200,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.all(12),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final t = items[i];
          return ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: CachedNetworkImage(
              imageUrl: t.backdropUrl ?? t.posterUrl ?? '',
              width: 300,
              fit: BoxFit.cover,
              errorWidget: (_, __, ___) => Container(color: Colors.grey.shade800),
            ),
          );
        },
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.items});
  final String title;
  final List<MediaTitle> items;
  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 16, 12, 8),
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
        SizedBox(
          height: 180,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final t = items[i];
              return SizedBox(
                width: 110,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: CachedNetworkImage(
                          imageUrl: t.posterUrl ?? '',
                          fit: BoxFit.cover,
                          width: double.infinity,
                          errorWidget: (_, __, ___) => Container(color: Colors.grey.shade800),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      t.displayTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
