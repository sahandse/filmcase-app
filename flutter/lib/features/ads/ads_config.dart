class AdPlacement {
  const AdPlacement({this.enabled=false,this.provider='',this.placementId='',this.imageUrl='',this.title='',this.linkUrl='',this.ageSafe=false});
  final bool enabled, ageSafe;
  final String provider, placementId, imageUrl, title, linkUrl;
  factory AdPlacement.fromJson(Map json) => AdPlacement(enabled:json['enabled']==true,provider:json['provider'] is String ? json['provider'] as String : '',placementId:json['placement_id'] is String ? (json['placement_id'] as String).trim() : '',imageUrl:json['image_url'] is String ? json['image_url'] as String : '',title:json['title'] is String ? json['title'] as String : '',linkUrl:json['link_url'] is String ? json['link_url'] as String : '',ageSafe:json['age_safe']==true);
}
class AdsConfig {
  const AdsConfig({this.enabled=false,this.appId='',this.networkAdsEligible=false,this.sdkPrivacyVerified=false,this.placements=const {}});
  final bool enabled, networkAdsEligible, sdkPrivacyVerified;
  final String appId;
  final Map<String,AdPlacement> placements;
  factory AdsConfig.fromBody(Map body,String platform) {
    final data=body['data'];
    if(data is! Map || data['platform']!=platform || data['placements'] is! Map) throw const FormatException('Invalid ads configuration');
    final slots=<String,AdPlacement>{};
    for(final entry in (data['placements'] as Map).entries) {
      if(entry.key is String && entry.value is Map) slots[entry.key as String]=AdPlacement.fromJson(entry.value as Map);
    }
    return AdsConfig(enabled:data['enabled']==true,appId:data['app_id'] is String ? (data['app_id'] as String).trim() : '',networkAdsEligible:data['network_ads_eligible']==true,sdkPrivacyVerified:data['sdk_privacy_verified']==true,placements:Map.unmodifiable(slots));
  }
  bool get sdkAllowed => enabled && appId.isNotEmpty && networkAdsEligible && sdkPrivacyVerified && placements.values.any((p)=>p.enabled && p.provider=='adivery' && p.placementId.isNotEmpty);
}
// Future placements are deliberately unavailable until real-device verification.
class AdFeatures {
  static const homeNative=false, detailBanner=false, beforePlay=false;
}
