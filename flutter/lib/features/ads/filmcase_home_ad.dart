import 'dart:io';
import 'package:adivery/adivery.dart';
import 'package:adivery/adivery_ads.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../core/family/family_mode.dart';
import 'ads_config.dart';
import 'ads_config_service.dart';

class HouseBanner extends StatelessWidget {
  const HouseBanner({super.key,required this.url});
  final String url;
  @override
  Widget build(BuildContext context)=>ExcludeFocus(child:CachedNetworkImage(
    imageUrl:url,
    imageBuilder:(context,provider)=>Padding(padding:const EdgeInsets.symmetric(horizontal:16,vertical:8),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Text('تبلیغات',style:TextStyle(fontSize:11,color:Colors.white60)),
      const SizedBox(height:4),
      AspectRatio(aspectRatio:16/3,child:ClipRRect(borderRadius:BorderRadius.circular(8),child:Image(image:provider,fit:BoxFit.cover))),
    ])),
    placeholder:(_,__)=>const SizedBox.shrink(),
    errorWidget:(_,__,___)=>const SizedBox.shrink(),
  ));
}
class FilmcaseHomeAd extends StatelessWidget {
  const FilmcaseHomeAd({super.key,this.tv=false});
  final bool tv;
  @override
  Widget build(BuildContext context)=>ValueListenableBuilder<bool>(
    valueListenable:FamilyMode.enabled,
    builder:(context,kids,_) {
      if(kids) return const SizedBox.shrink();
      return ValueListenableBuilder<AdsConfig>(valueListenable:AdsConfigService.instance.config,builder:(context,config,_) {
        final slot=config.placements['home_banner'];
        if(!config.enabled||slot==null||!slot.enabled) return const SizedBox.shrink();
        if(tv){
          final uri=Uri.tryParse(slot.imageUrl);
          if(slot.provider!='house'||!slot.ageSafe||uri==null||uri.scheme!='https'||uri.host.isEmpty||uri.userInfo.isNotEmpty) return const SizedBox.shrink();
          return HouseBanner(key:ValueKey(slot.imageUrl),url:slot.imageUrl);
        }
        if(!Platform.isAndroid||!config.sdkAllowed||slot.provider!='adivery'||slot.placementId.isEmpty||MediaQuery.sizeOf(context).width<320) return const SizedBox.shrink();
        return _NetworkBanner(key:ValueKey(config.appId+':'+slot.placementId),appId:config.appId,placementId:slot.placementId);
      });
    });
}
class _NetworkBanner extends StatefulWidget {
  const _NetworkBanner({super.key,required this.appId,required this.placementId});
  final String appId,placementId;
  @override
  State<_NetworkBanner> createState()=>_NetworkBannerState();
}
class _NetworkBannerState extends State<_NetworkBanner> {
  static String? _initializedApp;
  bool _ready=false,_failed=false;
  @override
  void initState(){
    super.initState();
    try{
      if(_initializedApp!=null&&_initializedApp!=widget.appId)return;
      if(_initializedApp==null){AdiveryPlugin.initialize(widget.appId);_initializedApp=widget.appId;}
      _ready=true;
    } catch(_){_failed=true;}
  }
  @override
  Widget build(BuildContext context){
    if(!_ready||_failed||FamilyMode.enabled.value)return const SizedBox.shrink();
    return Column(mainAxisSize:MainAxisSize.min,children:[
      const Text('تبلیغات',style:TextStyle(fontSize:11,color:Colors.white60)),
      Center(child:BannerAd(widget.placementId,BannerAdSize.BANNER,onError:(ad,error){if(mounted)setState(()=>_failed=true);})),
    ]);
  }
}
