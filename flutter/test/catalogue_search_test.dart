import 'package:flutter_test/flutter_test.dart';
import 'package:filmcase/core/search/catalogue_search.dart';
import 'package:filmcase/core/models/filmcase_models.dart';
void main(){
 test('normalizes Persian and Arabic characters and digits',(){
  expect(normalizeCatalogueQuery('  كيان ۱۲  '),'کیان 12');
  expect(isImdbQuery('TT۱۲۳۴۵۶۷'),isTrue);
 });
 test('combines all selected genres',(){
  final title=MediaTitle(genres:[Genre(id:1,name:'اکشن'),Genre(id:2,name:'درام')]);
  expect(matchesCatalogueGenres(title,{'اکشن','درام'}),isTrue);
  expect(matchesCatalogueGenres(title,{'اکشن','کمدی'}),isFalse);
 });
 test('exact IMDb match outranks name prefix',(){
  final title=MediaTitle(title:'Example',imdbId:'tt1234567');
  expect(catalogueSearchRank(title,'tt1234567'),4);
  expect(catalogueSearchRank(title,'example'),3);
  expect(catalogueSearchRank(title,'exam'),2);
 });
}
