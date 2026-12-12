import 'package:filmcase/features/player/source_selection.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final mp4 = {'url':'https://example.com/film.mp4','quality':'1080p'};
  final hls = {'url':'https://example.com/master.m3u8?ref=a%2Bb','quality':'HLS'};
  test('ordinary playback starts with eligible HLS, explicit link still overrides it', () {
    expect(preferredPlaybackSource([mp4,hls]), same(hls));
    expect(preferredPlaybackSource([mp4,hls],explicit:mp4), same(mp4));
  });
  test('ignores restricted links; fixed preference applies only without HLS', () {
    final blocked = {...hls,'access_mode':' PAID '};
    final lower = {'url':'https://example.com/small.mp4','quality':'720p'};
    expect(preferredPlaybackSource([mp4,blocked,lower],preferredFixedQuality:'720'),same(lower));
    expect(preferredPlaybackSource([blocked,{...mp4,'playable':false}]),isNull);
  });
  test('authentic audio language metadata does not mistake HLS or subtitle for language', () {
    expect(playbackAudioVersion({'variant':'dub'}),'دوبله فارسی');
    expect(playbackAudioVersion({'variant':'hls'}),isNull);
    expect(playbackAudioVersion({'audio_tag':'زیرنویس فارسی'}),isNull);
  });
}
