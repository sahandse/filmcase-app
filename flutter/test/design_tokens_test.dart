import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:filmcase/core/theme/app_theme.dart';
import 'package:filmcase/core/ui/cinema_skeleton.dart';
import 'package:filmcase/core/ui/filmcase_press.dart';
import 'package:filmcase/core/ui/filmcase_ui.dart';

void main() {
  test('mobile and TV themes follow the documented colour tokens', () {
    final mobile = AppTheme.dark();
    expect(mobile.colorScheme.primary, const Color(0xFFFF8A00));
    expect(mobile.colorScheme.onPrimary, const Color(0xFF000000));
    expect(mobile.scaffoldBackgroundColor, const Color(0xFF0C0C0C));
    final tv = TvTheme.dark();
    expect(tv.colorScheme.primary, const Color(0xFF4855A3));
    expect(tv.colorScheme.onPrimary, const Color(0xFFFFFFFF));
    expect(tv.scaffoldBackgroundColor, const Color(0xFF181818));
  });

  testWidgets('skeleton renders static placeholders when motion is reduced', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: Scaffold(body: CinemaSkeleton()),
      ),
    ));
    expect(find.byType(CinemaShimmerBox), findsWidgets);
    expect(find.byType(CinemaSkeleton), findsOneWidget);
  });

  testWidgets('poster fallback shows a movie icon frame', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: SizedBox(width: 120, height: 180, child: FilmcasePosterFallback()))));
    expect(find.byIcon(Icons.movie_outlined), findsOneWidget);
  });

  testWidgets('retry state exposes a recovery action', (tester) async {
    var retried = false;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: FilmcaseRetry(onRetry: () => retried = true))));
    await tester.tap(find.text('تلاش مجدد'));
    expect(retried, isTrue);
  });
}
