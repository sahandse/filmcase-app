import 'package:flutter/material.dart';

/// Route motion is intentionally short and disabled for reduced-motion users.
class CinemaTransition extends StatelessWidget {
  const CinemaTransition({super.key,required this.animation,required this.child});
  final Animation<double> animation;
  final Widget child;
  @override
  Widget build(BuildContext context){
    if(MediaQuery.disableAnimationsOf(context))return child;
    final curve=animation.drive(CurveTween(curve:Curves.easeOutCubic));
    return FadeTransition(opacity:curve,child:SlideTransition(position:curve.drive(Tween<Offset>(begin:const Offset(0,.025),end:Offset.zero)),child:child));
  }
}
