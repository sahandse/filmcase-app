import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:filmcase/core/ui/cinema_transition.dart';
void main(){
 testWidgets('reduced motion bypasses transition',(tester)async{
  await tester.pumpWidget(MaterialApp(home:MediaQuery(data:const MediaQueryData(disableAnimations:true),child:CinemaTransition(animation:const AlwaysStoppedAnimation<double>(0),child:const Text('جزئیات')))));
  expect(find.descendant(of:find.byType(CinemaTransition),matching:find.byType(SlideTransition)),findsNothing);
  expect(find.text('جزئیات'),findsOneWidget);
 });
 testWidgets('normal detail transition retains content',(tester)async{
  await tester.pumpWidget(MaterialApp(home:MediaQuery(data:const MediaQueryData(),child:CinemaTransition(animation:const AlwaysStoppedAnimation<double>(1),child:const Text('جزئیات')))));
  expect(find.descendant(of:find.byType(CinemaTransition),matching:find.byType(SlideTransition)),findsOneWidget);
  expect(find.text('جزئیات'),findsOneWidget);
 });
}
