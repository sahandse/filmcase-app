import 'package:flutter_test/flutter_test.dart';
import 'package:filmcase/core/models/filmcase_models.dart';
void main(){
 test('HLS is online only even if nested under a language group',(){
  final streams=MediaTitle.parseStreams({'dub':[{'url':'https://example.com/master.m3u8','downloadable':true}]});
  expect(isHlsMedia(streams.single),isTrue);
  expect(streams.single['downloadable'],isFalse);
  expect(mediaHasVariant(streams.single,'dub'),isFalse);
  expect(mediaVersionLabel(streams.single),'پخش آنلاین HLS');
 });
 test('direct file keeps language metadata',(){
  final stream={'url':'https://example.com/video.mp4','variant':'sub'};
  expect(isHlsMedia(stream),isFalse);
  expect(mediaHasVariant(stream,'sub'),isTrue);
 });
 test('extensionless HLS uses explicit protocol',(){
  expect(isHlsMedia({'url':'https://example.com/play','protocol':'hls'}),isTrue);
 });
}
