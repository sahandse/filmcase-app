import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:filmcase/core/ui/filmcase_ui.dart';
void main(){
 test('poster columns follow available logical width',(){
  expect(FilmcaseLayout.posterColumns(320),2);
  expect(FilmcaseLayout.posterColumns(393,dense:true),3);
  expect(FilmcaseLayout.posterColumns(840),5);
 });
 testWidgets('empty state provides accessible recovery action',(tester)async{
  var invoked=false;
  await tester.pumpWidget(MaterialApp(home:Scaffold(body:FilmcaseEmpty(icon:Icons.search_off,title:'نتیجه‌ای یافت نشد',actionLabel:'تلاش مجدد',onAction:()=>invoked=true))));
  expect(find.text('نتیجه‌ای یافت نشد'),findsOneWidget);
  await tester.tap(find.text('تلاش مجدد'));
  expect(invoked,isTrue);
 });
}
