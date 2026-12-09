import 'dart:convert';
import 'dart:io';
import 'package:adivery/adivery.dart';
import 'package:adivery/adivery_ads.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../core/api/api_client.dart';
import '../../core/di/service_locator.dart';
import '../../core/family/family_mode.dart';

class FilmcaseHomeAd extends StatefulWidget {
  const FilmcaseHomeAd({super.key, this.tv = false});
  final bool tv;
  @override
  State<FilmcaseHomeAd> createState() => _FilmcaseHomeAdState();
}
class _FilmcaseHomeAdState extends State<FilmcaseHomeAd> {
  static String? _initializedApp;
  String? _placement, _image;
  bool _failed = false;
  @override
  void initState() {
    super.initState();
    FamilyMode.enabled.addListener(_familyChanged);
    load();
  }
  void _familyChanged() {
    if (!mounted) return;
    setState(() { _placement = null; _image = null; _failed = false; });
    if (!FamilyMode.enabled.value) load();
  }
  @override
  void dispose() { FamilyMode.enabled.removeListener(_familyChanged); super.dispose(); }
  Future<void> load() async {
    if (FamilyMode.enabled.value) return;
    try {
      final result = await sl<ApiClient>().getRaw('/ads/config', queryParams: {'platform': widget.tv ? 'android_tv' : 'android'});
      if (!mounted || FamilyMode.enabled.value || !result.isSuccessful) return;
      final root = jsonDecode(result.rawBody);
      if (root is! Map || root['data'] is! Map) return;
      final data = root['data'] as Map;
      if (data['enabled'] != true) return;
      final placements = data['placements'];
      if (placements is! Map || placements['home_banner'] is! Map) return;
      final slot = placements['home_banner'] as Map;
      if (slot['enabled'] != true) return;
      if (slot['provider'] == 'house' && slot['age_safe'] == true) {
        final image = Uri.tryParse(slot['image_url']?.toString() ?? '');
        if (image != null && image.scheme == 'https' && image.host.isNotEmpty) setState(() => _image = image.toString());
        return;
      }
      // Never initialize a third-party SDK for unknown ages or without verified privacy settings.
      if (widget.tv || !Platform.isAndroid || slot['provider'] != 'adivery' || data['network_ads_eligible'] != true || data['sdk_privacy_verified'] != true) return;
      final app = data['app_id']?.toString().trim() ?? '';
      final placement = slot['placement_id']?.toString().trim() ?? '';
      if (app.isEmpty || placement.isEmpty || (_initializedApp != null && _initializedApp != app)) return;
      if (_initializedApp == null) {
        AdiveryPlugin.initialize(app);
        _initializedApp = app;
      }
      if (mounted && !FamilyMode.enabled.value) setState(() => _placement = placement);
    } catch (_) { /* Ads never interrupt browsing. */ }
  }
  @override
  Widget build(BuildContext context) {
    if (_failed || FamilyMode.enabled.value) return const SizedBox.shrink();
    final image = _image;
    if (image != null) return Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('تبلیغات', style: TextStyle(fontSize: 11, color: Colors.white60)),
      const SizedBox(height: 4),
      ClipRRect(borderRadius: BorderRadius.circular(8), child: CachedNetworkImage(imageUrl: image, width: double.infinity, height: widget.tv ? 96 : 72, fit: BoxFit.contain, errorWidget: (_, __, ___) => const SizedBox.shrink())),
    ]));
    final placement = _placement;
    if (placement == null || widget.tv || MediaQuery.sizeOf(context).width < 320) return const SizedBox.shrink();
    return Center(child: BannerAd(placement, BannerAdSize.BANNER, onError: (ad, error) { if (mounted) setState(() => _failed = true); }));
  }
}
