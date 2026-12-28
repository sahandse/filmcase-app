import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/api/api_constants.dart';
import '../../core/di/injection_container.dart';
import '../../core/storage/auth_storage.dart';
import '../../core/family/family_mode.dart';
import 'ads_config.dart';

class AdsConfigService with WidgetsBindingObserver {
  AdsConfigService._();
  static final instance=AdsConfigService._();
  final config=ValueNotifier<AdsConfig>(const AdsConfig());
  final _dio=Dio(BaseOptions(connectTimeout:const Duration(seconds:5),receiveTimeout:const Duration(seconds:5),followRedirects:false,responseType:ResponseType.plain,validateStatus:(_)=>true));
  static const ttl=Duration(minutes:30);
  late String _platform;
  bool _started=false;
  int _generation=0;
  Timer? _retry,_expiry;
  CancelToken? _request;
  String? _memoryBody,_memoryToken;
  DateTime? _memoryAt;
  // Only TV house configuration is persisted; network eligibility is session-only.
  String get _diskKey=>'filmcase_ads_cache_v3_$_platform';
  AuthStorage get _auth=>sl<AuthStorage>();
  SharedPreferences get _prefs=>sl<SharedPreferences>();
  void start({required bool tv}) {
    if(_started)return;
    _started=true;_platform=tv?'android_tv':'android';
    WidgetsBinding.instance.addObserver(this);
    _auth.sessionRevision.addListener(_sessionChanged);
    FamilyMode.enabled.addListener(_sessionChanged);
    unawaited(refresh());
  }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state){
    if(state==AppLifecycleState.resumed)unawaited(refresh());
  }
  void _clearMemory(){
    _memoryBody=null;_memoryToken=null;_memoryAt=null;
    _expiry?.cancel();config.value=const AdsConfig();
  }
  void _sessionChanged(){
    final gen=++_generation;
    _request?.cancel();_retry?.cancel();_clearMemory();
    unawaited(_resetSessionCache(gen));
  }
  Future<void> _resetSessionCache(int gen)async{
    try{await _prefs.remove(_diskKey);}catch(_){}
    if(_current(gen))await refresh();
  }
  bool _current(int gen)=>gen==_generation&&!FamilyMode.enabled.value;
  void _publish(AdsConfig value,DateTime at,int gen){
    if(!_current(gen))return;
    _expiry?.cancel();
    final age=DateTime.now().difference(at);
    if(age.isNegative||age>=ttl){config.value=const AdsConfig();return;}
    config.value=value;
    _expiry=Timer(ttl-age,(){if(identical(config.value,value))config.value=const AdsConfig();});
  }
  Future<void> refresh({bool retry=false})async{
    if(!_started)return;
    final gen=++_generation;
    _request?.cancel();_retry?.cancel();
    if(FamilyMode.enabled.value){_clearMemory();return;}
    final cancel=CancelToken();_request=cancel;
    String? token;
    try{
      token=await _auth.readToken();
      if(!_current(gen))return;
      if(_memoryToken!=token)_clearMemory();
      final response=await _dio.get<String>(ApiConstants.baseApiUrl+'/ads/config',queryParameters:{'platform':_platform},options:Options(headers:{'Accept':'application/json',if(token!=null&&token.isNotEmpty)'Authorization':'Bearer $token'}),cancelToken:cancel).timeout(const Duration(seconds:5),onTimeout:(){cancel.cancel();throw TimeoutException('Ads config');});
      if(!_current(gen))return;
      if(response.statusCode!=200){_clearMemory();await _prefs.remove(_diskKey);return;}
      final body=response.data??'';
      if(body.length>262144)throw const FormatException('Ads config too large');
      final parsed=AdsConfig.fromBody(jsonDecode(body) as Map,_platform);
      if((token==null||token.isEmpty)&&parsed.networkAdsEligible)throw const FormatException('Unexpected guest eligibility');
      final now=DateTime.now();
      _memoryBody=body;_memoryAt=now;_memoryToken=token;
      _publish(parsed,now,gen);
      // Persist only non-personalized guest TV payload. Account changes invalidate it.
      if(_platform=='android_tv'&&(token==null||token.isEmpty)){
        final safe=jsonDecode(body) as Map;
        (safe['data'] as Map)['network_ads_eligible']=false;
        await _prefs.setString(_diskKey,jsonEncode({'at':now.millisecondsSinceEpoch,'body':safe}));
        if(!_current(gen))await _prefs.remove(_diskKey);
      }
    }on TimeoutException{
      _fallback(gen,retry,token);
    }on DioException catch(e){
      if(e.type!=DioExceptionType.cancel)_fallback(gen,retry,token);
    }catch(_){
      if(_current(gen)){_clearMemory();try{await _prefs.remove(_diskKey);}catch(_){}}
    }
  }
  void _fallback(int gen,bool retry,String? token){
    if(!_current(gen))return;
    try{
      if(_memoryBody!=null&&_memoryAt!=null&&_memoryToken==token){
        _publish(AdsConfig.fromBody(jsonDecode(_memoryBody!) as Map,_platform),_memoryAt!,gen);
      }else if(_platform=='android_tv'&&(token==null||token.isEmpty)){
        final stored=jsonDecode(_prefs.getString(_diskKey)??'{}') as Map;
        final at=DateTime.fromMillisecondsSinceEpoch(stored['at'] as int);
        _publish(AdsConfig.fromBody(stored['body'] as Map,_platform),at,gen);
      }else{config.value=const AdsConfig();}
    }catch(_){config.value=const AdsConfig();}
    if(!retry)_retry=Timer(const Duration(seconds:15),(){if(_current(gen))unawaited(refresh(retry:true));});
  }
}
