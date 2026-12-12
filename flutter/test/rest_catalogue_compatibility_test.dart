import 'package:flutter_test/flutter_test.dart';
import 'package:filmcase/core/models/filmcase_models.dart';
void main(){
 test('nested catalogue pagination preserves totals and string ids',(){
  final page=PaginatedTitles.fromJson({'data':{'data':[{'id':'10','title':'Example'}],'current_page':'1','last_page':7,'total':121,'next_page_url':'?page=2'}});
  expect(page.items.single.id,10);
  expect(page.total,121);
  expect(page.lastPage,7);
  expect(page.nextPageUrl,'?page=2');
 });
 test('OMDb metadata fills missing catalogue fields without replacing local values',(){
  final title=MediaTitle.fromJson({'title':'عنوان فارسی','omdb':{'Title':'Example','Genre':'Drama, History','Language':'English','Released':'01 Jan 2000','Plot':'Description','totalSeasons':'2'}});
  expect(title.displayTitle,'عنوان فارسی');
  expect(title.genres.length,2);
  expect(title.languages,['English']);
  expect(title.totalSeasons,2);
 });
}
