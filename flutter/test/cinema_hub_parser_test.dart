import 'package:flutter_test/flutter_test.dart';
import 'package:filmcase/features/imdb_hub/data/datasources/imdb_hub_remote_datasource.dart';

void main() {
  test('weekend index links are read newest first', () {
    const html = '<a href="/weekend/2026W52/?ref=x">Dec 25-27</a><a href="/weekend/2026W51/?ref=x">Dec 18-20</a><a href="/weekend/">Index</a>';
    expect(boxOfficeWeekendUrls(html), [
      'https://www.boxofficemojo.com/weekend/2026W52/',
      'https://www.boxofficemojo.com/weekend/2026W51/',
    ]);
  });

  test('weekend chart rows parse title, gross and total', () {
    const html = '''
    <table>
      <tr><td class="mojo-field-type-rank">1</td><td>-</td>
        <td class="mojo-field-type-release"><a href="/release/rl1/">Zero A.D.</a></td>
        <td>\$14,436,128</td><td>-</td><td>3,355</td><td>-</td><td>\$4,302</td><td>\$14,436,128</td><td>1</td><td>Angel</td></tr>
      <tr><td class="mojo-field-type-rank">2</td><td>1</td>
        <td class="mojo-field-type-release"><a href="/release/rl2/">The Hunger Games</a></td>
        <td>\$13,365,048</td><td>-39.6%</td><td>3,405</td><td>-187</td><td>\$3,925</td><td>\$290,045,540</td><td>4</td><td>Lionsgate</td></tr>
      <tr><td class="mojo-field-type-rank">3</td><td>-</td>
        <td class="mojo-field-type-release"><a href="/release/rl3/">Upcoming</a></td>
        <td>-</td><td>-</td><td>-</td><td>-</td><td>-</td><td>-</td><td>-</td><td>-</td></tr>
    </table>''';
    final rows = parseBoxOfficeWeekend(html);
    expect(rows.length, 2);
    expect(rows.first['title'], 'Zero A.D.');
    expect(rows.first['weekend'], r'$14,436,128');
    expect(rows.first['total'], r'$14,436,128');
    expect(rows.first['url'], 'https://www.boxofficemojo.com/release/rl1/');
    expect(rows.last['rank'], '2');
    expect(rows.last['weeks'], '4');
    expect(rows.last['studio'], 'Lionsgate');
  });

  test('release calendar groups films under their date', () {
    const html = '''
    <table>
      <tr class="mojo-group-label"><th><span class="mojo-group-label-text">Fri Dec 18, 2026</span></th></tr>
      <tr><td class="mojo-field-type-release">
        <a href="/release/rl1/"><img src="/film-1.png"/></a>
        <div><a href="/release/rl1/"><h3>Dune: Part Three</h3></a></div>
      </td><td>Warner Bros.</td></tr>
      <tr class="mojo-group-label"><th><span class="mojo-group-label-text">Wed Dec 23, 2026</span></th></tr>
      <tr><td class="mojo-field-type-release">
        <a href="/release/rl2/"><img src="https://example.com/p.jpg"/></a>
        <div><a href="/release/rl2/"><h3>Another Film</h3></a></div>
      </td><td>Studio</td></tr>
    </table>''';
    final rows = parseBoxOfficeCalendar(html);
    expect(rows.length, 2);
    expect(rows.first['title'], 'Dune: Part Three');
    expect(rows.first['date'], '2026-12-18');
    expect(rows.first['image'], 'https://www.boxofficemojo.com/film-1.png');
    expect(rows.last['date'], '2026-12-23');
    expect(rows.last['image'], 'https://example.com/p.jpg');
  });

  test('RSS news parses title, link, image and date', () {
    const rss = '''<?xml version="1.0"?>
    <rss xmlns:media="http://search.yahoo.com/mrss/"><channel><title>Deadline</title>
      <item>
        <title>Golden Globes news</title>
        <link>https://deadline.com/2026/12/story/</link>
        <pubDate>Sat, 19 Dec 2026 03:18:00 +0000</pubDate>
        <media:content url="https://deadline.com/image.jpg" medium="image"/>
      </item>
    </channel></rss>''';
    final rows = parseRssFeed(rss);
    expect(rows.length, 1);
    expect(rows.first['title'], 'Golden Globes news');
    expect(rows.first['url'], 'https://deadline.com/2026/12/story/');
    expect(rows.first['image'], 'https://deadline.com/image.jpg');
    expect(rows.first['date'], '2026-12-19');
  });
}
