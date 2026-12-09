import 'package:flutter_test/flutter_test.dart';
import 'package:filmcase/core/models/filmcase_models.dart';
void main(){
 test('artwork only accepts explicit HTTPS URLs',(){
 expect(catalogueArtwork('https://example.com/logo.png'),isNotNull);
 expect(catalogueArtwork('http://example.com/logo.png'),isNull);
 expect(catalogueArtwork('N/A'),isNull);
 });
 test('cast preserves names without inventing image URLs',(){
 final people=CataloguePerson.parse(['Actor A',{'name':'Actor B','image_url':'https://example.com/photo.jpg'},'N/A']);
 expect(people.length,2);expect(people.first.imageUrl,isNull);expect(people.last.imageUrl,isNotNull);
 });
 test('new episode badge requires a known past release within seven days',(){
 final now=DateTime.utc(2026,12,9);
 expect(MediaEpisode(id:1,publishedAt:DateTime.utc(2026,12,5)).isRecentAt(now),isTrue);
 expect(MediaEpisode(id:2,publishedAt:DateTime.utc(2026,12,10)).isRecentAt(now),isFalse);
 expect(MediaEpisode(id:3).isRecentAt(now),isFalse);
 expect(MediaEpisode(id:4,publishedAt:DateTime.utc(2026,12,1)).isRecentAt(now),isFalse);
 });
}
