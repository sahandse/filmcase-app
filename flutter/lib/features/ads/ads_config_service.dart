import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/api/api_constants.dart';
import '../../core/di/service_locator.dart';
import '../../core/storage/auth_storage.dart';
import '../../core/family/family_mode.dart';
import 'ads_config.dart';

class AdsConfigService with WidgetsBindingObserver {
  AdsConfigService._();
  static final instance=AdsConfigService._();
  final config=ValueNotifier<AdsConfig>(const AdsConfig());
  final _dio=Dio(BaseOptions(connectTimeout:const Duration(seconds:5),receiveTimeout:const Duration(seconds:5),followRedirects:false,responseType:ResponseType.plain,validateStatus:(_)=>true));
  final _ttl=const Duration(minutes:30);
  late String _platform;
  bool _started=false;
  int _generation=0;
  Timer? _retry, _expiry;
  String? _memoryBody;
  DateTime? _memoryAt;
  // Adult eligibility is never stored in a public preferences cache.
  String get _diskKey=>'filmcase_ads_cache_v2_$_platform';
  AuthStorage get _auth=>sl<AuthStorage>();
  SharedPreferences get _prefs=>sl<SharedPreferences>();
  void start({required bool tv}) {
    if(_started) return;
    _started=true;
    _platform=tv?'android_tv':'android';
    WidgetsBinding.instance.addObserver(this);
    _auth.sessionRevision.addListener(_sessionChanged);
    FamilyMode.enabled.addListener(_familyChanged);
    unawaited(refresh());
  }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if(state==AppLifecycleState.resumed) unawaited(refresh());
  }
  void _sessionChanged() {
    ++_generation; _retry?.cancel(); _expiry?.cancel();
    _memoryBody=null; _memoryAt=null; config.value=const AdsConfig();
    unawaited(_resetSessionCache());
  }
  Future<void> _resetSessionCache() async {
    await _prefs.remove(_diskKey);
    await refresh();
  }
  void _familyChanged() {
    ++_generation; _retry?.cancel(); _expiry?.cancel();
    config.value=const AdsConfig();
    if(!FamilyMode.enabled.value) unawaited(refresh());
  }
  bool _current(int gen)=>gen==_generation&&!FamilyMode.enabled.value;
  void _publish(AdsConfig value,DateTime at,int gen) {
    if(!_current(gen)) return;
    _expiry?.cancel();
    final remaining=_ttl-DateTime.now().difference(at);
    if(remaining<=Duration.zero) {config.value=const AdsConfig();return;}
    config.value=value;
    _expiry=Timer(remaining,(){if(!FamilyMode.enabled.value && identical(config.value,value)) config.value=const AdsConfig();});
  }
  Future<void> refresh({bool retry=false}) async {
    if(!_started) return;
    final gen=++_generation;
    _retry?.cancel();
    if(FamilyMode.enabled.value){config.value=const AdsConfig();return;}
    final cancel=CancelToken();
    try {
      final token=await _auth.readToken();
      if(!_current(gen)) return;
      final response=await _dio.get<String>(ApiConstants.baseApiUrl+'/ads/config',queryParameters:{'platform':_platform},options:Options(headers:{'Accept':'application/json',if(token!=null&&token.isNotEmpty)'Authorization':'Bearer $token'}),cancelToken:cancel).timeout(const Duration(seconds:5),onTimeout:(){cancel.cancel();throw TimeoutException('Ads config');});
      if(!_current(gen)) return;
      if(response.statusCode!=200){
        _memoryBody=null;_memoryAt=null;_expiry?.cancel();config.value=const AdsConfig();
        await _prefs.remove(_diskKey);return;
      }
      final body=response.data??'';
      final parsed=AdsConfig.fromBody(jsonDecode(body) as Map,_platform);
      if((token==null||token.isEmpty)&&parsed.networkAdsEligible) throw const FormatException('Unexpected guest eligibility');
      final now=DateTime.now();
      _memoryBody=body;_memoryAt=now;
      // Disk cache may contain house ads, never reusable adult eligibility.
      final safe=jsonDecode(body) as Map;
      final data=safe['data'] as Map;
      data['network_ads_eligible']=false;
      await _prefs.setString(_diskKey,jsonEncode({'at':now.millisecondsSinceEpoch,'body':safe}));
      _publish(parsed,now,gen);
    } on TimeoutException {
      _fallback(gen,retry);
    } on DioException {
      _fallback(gen,retry);
    } catch (_) {
      if(_current(gen)){_memoryBody=null;_memoryAt=null;_expiry?.cancel();config.value=const AdsConfig();await _prefs.remove(_diskKey);}
    }
  }
  void _fallback(int gen,bool retry) {
    if(!_current(gen)) return;
    try {
      if(_memoryBody!=null&&_memoryAt!=null) {
        _publish(AdsConfig.fromBody(jsonDecode(_memoryBody!) as Map,_platform),_memoryAt!,gen);
      } else {
        final stored=jsonDecode(_prefs.getString(_diskKey)??'{}') as Map;
        final at=DateTime.fromMillisecondsSinceEpoch(stored['at'] as int);
        if(at.isAfter(DateTime.now())) throw const FormatException('Invalid timestamp');
        _publish(AdsConfig.fromBody(stored['body'] as Map,_platform),at,gen);
      }
    } catch (_) {config.value=const AdsConfig();}
    if(!retry) _retry=Timer(const Duration(seconds:15),(){if(_current(gen)) unawaited(refresh(retry:true));});
  }
}
