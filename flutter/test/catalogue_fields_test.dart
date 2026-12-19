import 'package:flutter_test/flutter_test.dart';
import 'package:filmcase/core/models/filmcase_models.dart';

void main() {
  test('API released and box_office fields are parsed', () {
    final title = MediaTitle.fromJson({
      'name': 'عنوان نمونه',
      'released': '2026-12-23',
      'box_office': r'$7,040,977',
      'year': 2026,
      'score': 7.9,
      'metascore': 68,
      'rt_score': 91,
      'imdb_votes': '12,345',
      'awards': '2 nominations',
      'production': 'Example Studio',
    });
    expect(title.releaseLabel, '2026-12-23');
    expect(title.releaseDate, DateTime(2026, 12, 23));
    expect(title.boxOffice, r'$7,040,977');
    expect(title.metascore, 68);
    expect(title.rtScore, 91);
    expect(title.imdbVotes, '12,345');
    expect(title.awards, '2 nominations');
    expect(title.production, 'Example Studio');
  });

  test('OMDb box office is used when the API has none', () {
    final title = MediaTitle.fromJson({
      'title': 'Example',
      'omdb': {'BoxOffice': r'$1,234,567', 'Metascore': '70'},
    });
    expect(title.boxOffice, r'$1,234,567');
    expect(title.metascore, 70);
  });

  test('episode released date is accepted', () {
    final episode = MediaEpisode.fromJson({'id': 4, 'released': '2026-12-18'});
    expect(episode.publishedAt, DateTime(2026, 12, 18));
  });
}
