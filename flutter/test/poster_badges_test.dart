import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:filmcase/core/theme/app_theme.dart';
import 'package:filmcase/core/ui/poster_badges.dart';

void main() {
  testWidgets('poster keeps type, gold rating and audio variants only', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 160,
          height: 240,
          child: PosterBadges(
            title: MediaTitle(
              type: 'movie',
              year: 2025,
              rating: 8.2,
              imdbRating: 8.2,
              genres: [Genre(id: 1, name: 'اکشن')],
              variants: ['dub', 'sub'],
            ),
          ),
        ),
      ),
    ));
    expect(find.text('فیلم'), findsOneWidget);
    expect(find.text('★ 8.2'), findsOneWidget);
    expect(find.text('دوبله'), findsOneWidget);
    expect(find.text('زیرنویس'), findsOneWidget);
    expect(find.text('اکشن'), findsNothing);
    expect(find.text('2025'), findsNothing);
    final rating = tester.widget<Text>(find.text('★ 8.2'));
    expect(rating.style?.color, AppColors.rating);
  });

  testWidgets('series type badge is shown', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SizedBox(width: 160, height: 240, child: PosterBadges(title: MediaTitle(type: 'series'))))));
    expect(find.text('سریال'), findsOneWidget);
  });

  testWidgets('unknown metadata remains hidden', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SizedBox(width: 100, height: 140, child: PosterBadges(title: MediaTitle())))));
    expect(find.byType(Text), findsNothing);
  });
}
