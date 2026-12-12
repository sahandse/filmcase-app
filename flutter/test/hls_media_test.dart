import 'package:flutter_test/flutter_test.dart';
import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:filmcase/features/player/playback_engine.dart';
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
 test('HLS aliases reach the canonical player URL without touching the signature', () {
  const url = 'https://example.com/api/play?ref=a%2Bb%3D&order=1';
  final stream = MediaTitle.parseStreams({'dub': [
   {'url':'', 'hls_url':url, 'playable':true, 'downloadable':true}
  ]}).single;
  expect(stream['url'], url);
  expect(stream['playable'], isTrue);
  expect(isHlsMedia(stream), isTrue);
  expect(stream['downloadable'], isFalse);
 });
 test('MIME parameters and explicit HLS quality are understood', () {
  expect(isHlsMedia({'stream_url':'https://example.com/api/play',
    'mime_type':'application/vnd.apple.mpegurl; charset=utf-8'}), isTrue);
  expect(isHlsMedia({'url':'https://example.com/api/play', 'quality':'HLS'}), isTrue);
  expect(isHlsMedia({'url':'https://example.com/video.mp4?label=.m3u8'}), isFalse);
 });
 test('provider access refusal is different from format or decoder errors', () {
  expect(isPlaybackAccessDenied('InvalidResponseCodeException: Response code: 403'), isTrue);
  expect(isPlaybackAccessDenied('Failed to open: HTTP error 401 Unauthorized'), isTrue);
  expect(isPlaybackAccessDenied('HTTP error 404'), isFalse);
  expect(isPlaybackAccessDenied('Unsupported format 403'), isFalse);
  expect(isPlaybackAccessDenied(const FilmcasePlaybackRefused()), isTrue);
 });
}
