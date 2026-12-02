import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:filmcase_app/theme/theme_settings.dart';
import 'package:filmcase_app/theme/app_theme.dart';
import 'package:filmcase_app/screens/profile_screen.dart';
void main() {
  setUp(() { SharedPreferences.setMockInitialValues({}); });
  test('dark is default; chosen mode persists and is restored', () async {
    final settings = ThemeSettings.instance;
    await settings.load();
    expect(settings.value, ThemeMode.dark);
    await settings.setMode(ThemeMode.light);
    expect((await SharedPreferences.getInstance()).getString('filmcase_theme'), 'light');
    await settings.load();
    expect(settings.value, ThemeMode.light);
  });
  testWidgets('profile theme controls update inherited colors and retain RTL', (tester) async {
    await ThemeSettings.instance.load();
    await tester.pumpWidget(ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeSettings.instance,
      builder: (_, mode, __) => MaterialApp(theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme, themeMode: mode,
        home: const Directionality(textDirection: TextDirection.rtl, child: ProfileScreen()))));
    await tester.tap(find.text('روشن'));
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(find.byType(ProfileScreen))).brightness, Brightness.light);
    expect(Directionality.of(tester.element(find.byType(ProfileScreen))), TextDirection.rtl);
    expect(tester.takeException(), isNull);
  });
}
