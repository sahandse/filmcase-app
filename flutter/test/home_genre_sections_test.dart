import 'package:flutter_test/flutter_test.dart';
import 'package:filmcase/core/models/filmcase_models.dart';
void main(){
 test('genre rails use real catalogue and deduplicate titles',(){
  final a=MediaTitle(slug:'a',genres:[Genre(id:1,name:'اکشن')]);
  final b=MediaTitle(slug:'b',genres:[Genre(id:1,name:'اکشن'),Genre(id:2,name:'درام')]);
  final rows=homeGenreSections([a,b,a]);
  expect(rows.first.title,'اکشن');
  expect(rows.first.items,[a,b]);
  expect(rows.last.items,[b]);
 });
 test('featured banners do not become ordinary fallback sections',(){
  final feed=HomeFeed.fromJson({'featured':[{'slug':'a','title':'A'}]});
  expect(feed.banners.length,1);
  expect(feed.sections,isEmpty);
 });
 test('empty aliases do not hide selected featured titles or the live spotlight', () {
  final feed=HomeFeed.fromJson({'data':{
   'banners':[], 'slider': [],
   'featured': [{'slug':'a','title':'A','poster_url':'https://example.com/a.jpg'}],
   'spotlight': {'slug':'b','title':'B','poster_url':'https://example.com/b.jpg'},
  }});
  expect(feed.banners.map((t)=>t.slug), ['a']);
  expect(feed.banners.single.posterUrl, 'https://example.com/a.jpg');
  final liveShape=HomeFeed.fromJson({'data':{
   'spotlight': {'slug':'b','title':'B','poster_url':'https://example.com/b.jpg',
     'backdrop_url':'https://example.com/backdrop.jpg'},
  }});
  expect(liveShape.banners.single.posterUrl, 'https://example.com/b.jpg');
 });
}
