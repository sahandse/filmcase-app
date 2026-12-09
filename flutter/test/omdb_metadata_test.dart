import 'package:flutter_test/flutter_test.dart';
import 'package:filmcase/core/models/filmcase_models.dart';
void main(){
 test('explicit IMDb score takes priority over generic score',(){
  final t=MediaTitle.fromJson({'score':6.2,'imdb_rating':'8.4','year':'2025'});
  expect(t.imdbRating,8.4);expect(t.rating,8.4);expect(t.year,2025);
 });
 test('nested OMDb metadata supports numeric strings and year ranges',(){
  final t=MediaTitle.fromJson({'omdb':{'imdbRating':'7.9','imdbID':'tt1234567','Year':'2020–2024','Runtime':'95 min'}});
  expect(t.imdbRating,7.9);expect(t.imdbId,'tt1234567');expect(t.year,2020);expect(t.runtime,95);
 });
 test('missing IMDb rating is not inferred from generic rating',(){
  final t=MediaTitle.fromJson({'imdb_rating':'N/A','score':7.2,'year':'N/A'});
  expect(t.imdbRating,isNull);expect(t.rating,7.2);expect(t.year,isNull);
 });
}
