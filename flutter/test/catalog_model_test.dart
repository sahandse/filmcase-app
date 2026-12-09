import 'package:flutter_test/flutter_test.dart';
import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:filmcase/features/history/watch_history.dart';

void main() {
  test('country values normalize and ignore missing metadata', () {
    expect(MediaTitle.parseNames('Iran, France، Iran, N/A'), ['Iran','France']);
    expect(MediaTitle.parseNames(null), isEmpty);
  });
  test('variant labels only appear for available metadata', () {
    final title = MediaTitle(variants: ['دوبله فارسی']);
    expect(title.hasVariant('dub'), isTrue);
    expect(title.hasVariant('sub'), isFalse);
    expect(MediaTitle().hasVariant('dub'), isFalse);
  });
  test('history progress is bounded', () {
    expect(WatchHistory.progress({'position': 50,'duration': 100}), .5);
    expect(WatchHistory.progress({'position': 150,'duration': 100}), 1);
    expect(WatchHistory.progress({'position': 0,'duration': 0}), 0);
  });
}
