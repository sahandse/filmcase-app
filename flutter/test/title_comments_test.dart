import 'package:filmcase/core/models/title_comment.dart';
import 'package:filmcase/features/downloads/tondro_launcher.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parse keeps valid comments and skips empty bodies', () {
    final comments = MediaComment.parse([
      {
        'author_name': 'سارا محمدی',
        'rating': 9,
        'body': 'خیلی خوب بود',
        'created_at': '2026-12-27T10:00:00Z',
      },
      {'author_name': 'بدون متن', 'body': '  '},
      'not a map',
    ]);

    expect(comments.length, 1);
    expect(comments.first.authorName, 'سارا محمدی');
    expect(comments.first.rating, 9);
    expect(comments.first.createdAt, isNotNull);
  });

  test('parse returns an empty list for missing data', () {
    expect(MediaComment.parse(null), isEmpty);
    expect(MediaComment.parse({'author_name': 'x'}), isEmpty);
  });

  test('Tondro intents use full Android action names', () {
    expect(tondroViewAction, 'android.intent.action.VIEW');
    expect(tondroSendAction, 'android.intent.action.SEND');
    expect(tondroExtraText, 'android.intent.extra.TEXT');
  });
}
