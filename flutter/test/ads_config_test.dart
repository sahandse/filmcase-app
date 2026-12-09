import 'package:flutter_test/flutter_test.dart';
import 'package:filmcase/features/ads/ads_config.dart';

Map<String,dynamic> payload({bool enabled=true,bool eligible=true,bool privacy=true,String id='test-app',String placement='test-placement'}) => {
  'data':{'platform':'android','enabled':enabled,'app_id':id,'network_ads_eligible':eligible,'sdk_privacy_verified':privacy,'placements':{'home_banner':{'enabled':true,'provider':'adivery','placement_id':placement}}}
};
void main(){
  test('SDK requires all server gates',(){
    expect(AdsConfig.fromBody(payload(),'android').sdkAllowed,isTrue);
    expect(AdsConfig.fromBody(payload(enabled:false),'android').sdkAllowed,isFalse);
    expect(AdsConfig.fromBody(payload(eligible:false),'android').sdkAllowed,isFalse);
    expect(AdsConfig.fromBody(payload(privacy:false),'android').sdkAllowed,isFalse);
    expect(AdsConfig.fromBody(payload(id:''),'android').sdkAllowed,isFalse);
    expect(AdsConfig.fromBody(payload(placement:''),'android').sdkAllowed,isFalse);
  });
  test('TV house banner never permits SDK',(){
    final config=AdsConfig.fromBody({'data':{'platform':'android_tv','enabled':true,'placements':{'home_banner':{'enabled':true,'provider':'house','image_url':'https://example.invalid/banner.png','age_safe':true}}}},'android_tv');
    expect(config.sdkAllowed,isFalse);
    expect(config.placements['home_banner']!.ageSafe,isTrue);
  });
  test('wrong platform and malformed body fail closed',(){
    expect(()=>AdsConfig.fromBody(payload(),'android_tv'),throwsFormatException);
    expect(()=>AdsConfig.fromBody({},'android'),throwsFormatException);
  });
  test('TV refuses network SDK even with unexpected adult flags',(){
    final body=payload();
    (body['data'] as Map)['platform']='android_tv';
    expect(AdsConfig.fromBody(body,'android_tv').sdkAllowed,isFalse);
  });
  test('TV banner requires HTTPS, enabled and age safe',(){
    AdsConfig tv(String url,bool safe,{bool enabled=true})=>AdsConfig.fromBody({'data':{'platform':'android_tv','enabled':enabled,'placements':{'home_banner':{'enabled':true,'provider':'house','image_url':url,'age_safe':safe}}}},'android_tv');
    expect(tv('https://example.invalid/banner.png',true).tvHomeBanner,isNotNull);
    expect(tv('http://example.invalid/banner.png',true).tvHomeBanner,isNull);
    expect(tv('https://example.invalid/banner.png',false).tvHomeBanner,isNull);
    expect(tv('https://example.invalid/banner.png',true,enabled:false).tvHomeBanner,isNull);
  });
  test('unsupported placements cannot activate home banner',(){
    final body=payload();
    (body['data'] as Map)['placements']={'before_play':{'enabled':true,'provider':'adivery','placement_id':'test'}};
    expect(AdsConfig.fromBody(body,'android').networkHomeBanner,isNull);
  });
  test('future placements remain off',(){
    expect(AdFeatures.homeNative,isFalse);
    expect(AdFeatures.detailBanner,isFalse);
    expect(AdFeatures.beforePlay,isFalse);
  });
}
