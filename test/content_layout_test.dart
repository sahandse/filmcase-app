import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:filmcase_app/models/title_item.dart';
import 'package:filmcase_app/theme/app_theme.dart';
import 'package:filmcase_app/widgets/movie_card.dart';
void main() {
  for (final dark in [true, false]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('poster card fits narrow grid, dark=$dark scale=$scale', (tester) async {
        final item = TitleItem(id: 1, kind: 'movie', title: 'A title', titleFa: 'نام بلند فیلم برای بررسی چیدمان و خوانایی', year: '2026');
        await tester.pumpWidget(MaterialApp(theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
          home: MediaQuery(data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: Scaffold(body: Center(child: SizedBox(width: 100, height: 180,
              child: MovieCard(item: item, width: double.infinity, onTap: () {})))))));
        expect(tester.takeException(), isNull);
      });
    }
  }
}
