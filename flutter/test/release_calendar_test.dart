import 'package:flutter_test/flutter_test.dart';
import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:filmcase/features/calendar/release_calendar.dart';
void main(){
 test('calendar includes only recorded dates inside inclusive range and deduplicates',(){
  final title=MediaTitle(slug:'series',seasons:[MediaSeason(id:1,episodes:[MediaEpisode(id:1,publishedAt:DateTime(2026,12,12,23)),MediaEpisode(id:2),MediaEpisode(id:3,publishedAt:DateTime(2026,12,13))])]);
  final rows=catalogueReleases([title,title],DateTime(2026,12,12),DateTime(2026,12,12));
  expect(rows.length,1);
  expect(rows.single.episode.id,1);
  expect(rows.single.available,isFalse);
 });
}
