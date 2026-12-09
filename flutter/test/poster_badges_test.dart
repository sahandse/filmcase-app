import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:filmcase/core/ui/poster_badges.dart';
void main(){
 testWidgets('poster shows actual year rating and both variants',(tester)async{
  await tester.pumpWidget(MaterialApp(home:Scaffold(body:SizedBox(width:160,height:240,child:PosterBadges(title:MediaTitle(year:2025,rating:8.2,imdbRating:8.2,variants:['dub','sub']))))));
  expect(find.text('2025'),findsOneWidget);
  expect(find.text('IMDb 8.2'),findsOneWidget);
  expect(find.text('دوبله'),findsOneWidget);
  expect(find.text('زیرنویس'),findsOneWidget);
 });
 testWidgets('unknown metadata remains hidden',(tester)async{
  await tester.pumpWidget(MaterialApp(home:Scaffold(body:SizedBox(width:100,height:140,child:PosterBadges(title:MediaTitle())))));
  expect(find.byType(Text),findsNothing);
 });
}
