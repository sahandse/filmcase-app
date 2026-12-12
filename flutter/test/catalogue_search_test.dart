import 'package:flutter_test/flutter_test.dart';
import 'package:filmcase/core/search/catalogue_search.dart';
import 'package:filmcase/core/models/filmcase_models.dart';

void main() {
  test('normalizes Arabic/Persian script, half-space, accents and digits', () {
    expect(normalizeCatalogueQuery('  كِيان ۱۲  '), 'کیان 12');
    expect(normalizeCatalogueQuery('\u200cگربه\u200cای\u00a0  '), 'گربه ای');
    expect(isImdbQuery('TT۱۲۳۴۵۶۷'), isTrue);
    expect(catalogueSearchQueries('كفش').first, 'کفش');
    expect(catalogueSearchQueries('پسر گربه ای'), contains('پسر گربه\u200cای'));
    expect(catalogueSearchQueries('Percy Jackson'), ['percy jackson']);
    expect(catalogueSearchQueries('  ی\u200c '), isEmpty);
  });

  test('combines all selected genres', () {
    final title = MediaTitle(genres: [Genre(id: 1, name: 'اکشن'), Genre(id: 2, name: 'درام')]);
    expect(matchesCatalogueGenres(title, {'اکشن', 'درام'}), isTrue);
    expect(matchesCatalogueGenres(title, {'اکشن', 'کمدی'}), isFalse);
  });

  test('matches Persian and original names and ranks exact ID/name above prefixes', () {
    final title = MediaTitle(title: 'کفش‌هایم کو', originalTitle: 'Where Are My Shoes?',
      imdbId: 'tt1234567', slug: 'shoes');
    final prefix = MediaTitle(title: 'کفش‌هایم کو ۲', slug: 'shoes2');
    final irrelevant = MediaTitle(title: 'نام دیگر', slug: 'other');
    expect(catalogueSearchRank(title, 'tt1234567'), 6);
    expect(catalogueSearchRank(title, 'كفشهايم كو'), greaterThan(0));
    expect(catalogueSearchRank(title, 'where are my shoes?'), 5);
    expect(catalogueSearchRank(title, 'where are'), 3);
    expect(catalogueSearchRank(title, 'tt7654321'), 0);
    expect(mergeCatalogueSearch([prefix], [irrelevant, title, title], 'کفشهایم کو'),
      [title, prefix]);
  });

  test('exact release year combines with actual dub/subtitle variant', () {
    final dubbed = MediaTitle(year: 2020, streams: [{'variant': 'dub', 'url': 'https://example.com/a.mp4'}]);
    final subbed = MediaTitle(year: 2021, streams: [{'variant': 'sub', 'url': 'https://example.com/b.mp4'}]);
    final noVariant = MediaTitle(year: 2020);
    expect(catalogueResultYears([dubbed, subbed, noVariant, MediaTitle()]), [2021, 2020]);
    expect(matchesCatalogueRelease(dubbed, year: 2020, variant: 'dub'), isTrue);
    expect(matchesCatalogueRelease(dubbed, year: 2021, variant: 'dub'), isFalse);
    expect(matchesCatalogueRelease(subbed, year: 2021, variant: 'dub'), isFalse);
    expect(matchesCatalogueRelease(subbed, year: 2021, variant: 'sub'), isTrue);
    expect(matchesCatalogueRelease(noVariant, year: 2020, variant: 'dub'), isFalse);
  });

  test('search follows meta-only pagination and rejects unsafe next links', () {
    const current = CatalogueSearchCursor('کیان');
    final next = nextCatalogueSearchPage(PaginatedTitles(page: 1, lastPage: 2), current);
    expect(next?.query, 'کیان');
    expect(next?.page, 2);
    expect(next?.url, isNull);
    expect(nextCatalogueSearchPage(PaginatedTitles(page: 2, lastPage: 2), next!), isNull);
    final linked = nextCatalogueSearchPage(PaginatedTitles(nextPageUrl: '?page=2'), current);
    expect(Uri.parse(linked!.url!).queryParameters['page'], '2');
    expect(nextCatalogueSearchPage(PaginatedTitles(nextPageUrl: 'https://example.net/api/v1/titles?page=2'), current), isNull);
    expect(nextCatalogueSearchPage(PaginatedTitles(nextPageUrl: 'mailto:x@example.com'), current), isNull);
  });
}
