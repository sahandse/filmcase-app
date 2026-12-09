import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:filmcase/core/ui/filmcase_ui.dart';
void main(){
 testWidgets('retry invokes recovery action',(tester)async{
  var calls=0;
  await tester.pumpWidget(MaterialApp(home:Scaffold(body:FilmcaseRetry(onRetry:()=>calls++))));
  await tester.tap(find.text('تلاش مجدد'));
  expect(calls,1);
 });
 testWidgets('loading renders a progress indicator',(tester)async{
  await tester.pumpWidget(const MaterialApp(home:Scaffold(body:FilmcaseLoading())));
  expect(find.descendant(of:find.byType(FilmcaseLoading),matching:find.byType(CircularProgressIndicator)),findsOneWidget);
 });
}
