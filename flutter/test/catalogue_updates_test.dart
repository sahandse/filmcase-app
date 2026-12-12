import 'package:flutter_test/flutter_test.dart';
import 'package:filmcase/core/models/filmcase_models.dart';
void main(){
 test('updated titles sort by real timestamps, not release year',(){
  final a=MediaTitle.fromJson({'slug':'old','year':1999,'updated_at':'2026-12-10T12:00:00Z'});
  final b=MediaTitle.fromJson({'slug':'new','year':2026,'updated_at':'2026-12-01T12:00:00Z'});
  final c=MediaTitle(slug:'unknown',year:2026);
  expect(catalogueUpdatedFirst([c,b,a]),[a,b,c]);
  expect(recentlyUpdatedTitles([b,a,a,c]),[a,b]);
 });
 test('missing date does not become an update',(){
  expect(latestCatalogueUpdate([null,'N/A','']),isNull);
 });
}
