import 'package:flutter_test/flutter_test.dart';
import 'package:filmcase/core/models/filmcase_models.dart';
void main(){
 test('grouping keeps HLS separate from dubbed and subtitled files',(){
  final groups=groupMediaSources([
   {'url':'https://example.com/a.m3u8','variant':'dub'},
   {'url':'https://example.com/b.mp4','variant':'dub'},
   {'url':'https://example.com/c.mp4','variant':'sub'},
  ]);
  expect(groups.keys,['پخش آنلاین HLS','دوبله فارسی','زیرنویس فارسی']);
 });
 test('sizes use actual labels or explicit bytes only',(){
  expect(mediaSizeLabel({'size':'720 MB'}),'720 MB');
  expect(mediaSizeLabel({'size_bytes':1048576}),'1.0 MB');
  expect(mediaSizeLabel({'size':720}),'');
  expect(mediaSizeLabel({'url':'https://example.com/a.m3u8','size':'720 MB'}),'');
 });
}
