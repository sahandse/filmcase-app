import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:filmcase_app/models/home_feed.dart';
import 'package:filmcase_app/screens/home_screen.dart';
import 'package:filmcase_app/services/api_service.dart';
import 'package:filmcase_app/theme/app_theme.dart';
import 'package:filmcase_app/widgets/hero_carousel.dart';
void main() {
  const first = {'id':1,'kind':'movie','title':'First unit title','title_fa':'عنوان اول','year':'2026'};
  const second = {'id':2,'kind':'movie','title':'Second unit title','title_fa':'عنوان دوم','year':'2025'};
  test('explicit empty layout never falls back to latest or hidden rows', () {
    final feed = HomeFeed.fromJson({'sections': [],'slides': [],'latest':[first], 'movies':[first]});
    expect(feed.sections,isEmpty);expect(feed.slides,isEmpty);
  });
  test('central legacy API remains usable without local data', () {
    final feed = HomeFeed.fromJson({'latest':[first], 'movies':[first]});
    expect(feed.slides.first.item.id,1);expect(feed.sections.first.items.first.id,1);
  });
  test('platform images resolve at the API boundary and filters are preserved', () async {
    final api = ApiService(endpoint:'https://example.test/filmcase/api.php',client:MockClient((_) async => http.Response(jsonEncode({
      'sections':[{'id':'chosen','title':'انتخاب مدیر','curated':false,'filters':{'kind':'movie','access':'paid'},'items':[first]}],
      'slides':[{'item':first,'image_mobile':'uploads/hero.jpg','image_tv':'https://example.test/tv.jpg'}],
    }),200,headers:{'content-type':'application/json; charset=utf-8'})));
    addTearDown(api.close);
    final feed = await api.getHomeLayout();
    expect(feed.slides.first.mobile,'https://example.test/filmcase/uploads/hero.jpg');
    expect(feed.sections.first.filters['access'],'paid');
  });
  testWidgets('home renders configured sections in order and respects disabled slider', (tester) async {
    final api = ApiService(client:MockClient((request) async {
      expect(request.url.queryParameters['route'],'home');
      return http.Response(jsonEncode({'slides':[],'latest':[first], 'sections':[
        {'id':'second','title':'ردیف دوم','curated':true,'items':[second]},
        {'id':'first','title':'ردیف اول','curated':true,'items':[first]},
      ]}),200,headers:{'content-type':'application/json; charset=utf-8'});
    }));
    addTearDown(api.close);
    await tester.pumpWidget(MaterialApp(theme:AppTheme.darkTheme,
      home:Directionality(textDirection:TextDirection.rtl,child:HomeScreen(api:api))));
    await tester.pumpAndSettle();
    expect(find.byType(HeroCarousel),findsNothing);
    expect(find.text('ردیف دوم'),findsOneWidget);
    expect(tester.getTopLeft(find.text('ردیف دوم')).dy, lessThan(tester.getTopLeft(find.text('ردیف اول')).dy));
    expect(find.text('همه'),findsNothing); // curated lists have no misleading unfiltered "all" link
    expect(tester.takeException(),isNull);
  });
}
