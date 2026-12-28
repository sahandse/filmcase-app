import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/api/api_constants.dart';
import '../../core/di/injection_container.dart';
import '../../core/storage/auth_storage.dart';
import '../../core/family/family_mode.dart';
import 'ads_config.dart';
import 'domain/usecases/load_ads_config_usecase.dart';

@lazySingleton
class AdsConfigService with WidgetsBindingObserver {
  AdsConfigService(this._usecase, this._auth, this._prefs);

  final LoadAdsConfigUseCase _usecase;
  final AuthStorage _auth;
  final SharedPreferences _prefs;

  static AdsConfigService get instance => sl<AdsConfigService>();

  final config = ValueNotifier<AdsConfig>(const AdsConfig());
  static const ttl = Duration(minutes: 30);
  late String _platform;
  bool _started = false;
  int _generation = 0;
  Timer? _retry, _expiry;
  String? _memoryBody, _memoryToken;
  DateTime? _memoryAt;
  String get _diskKey => 'filmcase_ads_cache_v3_$_platform';
  void start({required bool tv}) {
    if (_started) return;
    _started = true;
    _platform = tv ? 'android_tv' : 'android';
    WidgetsBinding.instance.addObserver(this);
    _auth.sessionRevision.addListener(_sessionChanged);
    FamilyMode.enabled.addListener(_sessionChanged);
    unawaited(refresh());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(refresh());
  }

  void _clearMemory() {
    _memoryBody = null;
    _memoryToken = null;
    _memoryAt = null;
    _expiry?.cancel();
    config.value = const AdsConfig();
  }

  void _sessionChanged() {
    final gen = ++_generation;
    _retry?.cancel();
    _clearMemory();
    unawaited(_resetSessionCache(gen));
  }

  Future<void> _resetSessionCache(int gen) async {
    try {
      await _prefs.remove(_diskKey);
    } catch (_) {}
    if (_current(gen)) await refresh();
  }

  bool _current(int gen) => gen == _generation && !FamilyMode.enabled.value;

  void _publish(AdsConfig value, DateTime at, int gen) {
    if (!_current(gen)) return;
    _expiry?.cancel();
    final age = DateTime.now().difference(at);
    if (age.isNegative || age >= ttl) {
      config.value = const AdsConfig();
      return;
    }
    config.value = value;
    _expiry = Timer(ttl - age, () {
      if (identical(config.value, value)) config.value = const AdsConfig();
    });
  }

  Future<void> refresh({bool retry = false}) async {
    if (!_started) return;
    final gen = ++_generation;
    _retry?.cancel();
    if (FamilyMode.enabled.value) {
      _clearMemory();
      return;
    }
    String? token;
    try {
      token = await _auth.readToken();
      if (!_current(gen)) return;
      if (_memoryToken != token) _clearMemory();
      final response = await _usecase(_platform);
      if (!_current(gen)) return;
      if (response.statusCode == 0) {
        _fallback(gen, retry, token);
        return;
      }
      if (response.statusCode != 200) {
        _clearMemory();
        await _prefs.remove(_diskKey);
        return;
      }
      final body = response.rawBody;
      if (body.length > 262144) throw const FormatException('Ads config too large');
      final parsed = AdsConfig.fromBody(jsonDecode(body) as Map, _platform);
      if ((token == null || token.isEmpty) && parsed.networkAdsEligible) throw const FormatException('Unexpected guest eligibility');
      final now = DateTime.now();
      _memoryBody = body;
      _memoryAt = now;
      _memoryToken = token;
      _publish(parsed, now, gen);
      if (_platform == 'android_tv' && (token == null || token.isEmpty)) {
        final safe = jsonDecode(body) as Map;
        (safe['data'] as Map)['network_ads_eligible'] = false;
        await _prefs.setString(_diskKey, jsonEncode({'at': now.millisecondsSinceEpoch, 'body': safe}));
        if (!_current(gen)) await _prefs.remove(_diskKey);
      }
    } catch (_) {
      if (_current(gen)) {
        _clearMemory();
        try {
          await _prefs.remove(_diskKey);
        } catch (_) {}
      }
    }
  }

  void _fallback(int gen, bool retry, String? token) {
    if (!_current(gen)) return;
    try {
      if (_memoryBody != null && _memoryAt != null && _memoryToken == token) {
        _publish(AdsConfig.fromBody(jsonDecode(_memoryBody!) as Map, _platform), _memoryAt!, gen);
      } else if (_platform == 'android_tv' && (token == null || token.isEmpty)) {
        final stored = jsonDecode(_prefs.getString(_diskKey) ?? '{}') as Map;
        final at = DateTime.fromMillisecondsSinceEpoch(stored['at'] as int);
        _publish(AdsConfig.fromBody(stored['body'] as Map, _platform), at, gen);
      } else {
        config.value = const AdsConfig();
      }
    } catch (_) {
      config.value = const AdsConfig();
    }
    if (!retry) _retry = Timer(const Duration(seconds: 15), () {
      if (_current(gen)) unawaited(refresh(retry: true));
    });
  }
}
EOF
echo done