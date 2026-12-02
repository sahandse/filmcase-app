import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:filmcase_app/screens/main_shell_screen.dart';
import 'package:filmcase_app/theme/app_theme.dart';
void main() {
  for (final width in [360.0, 800.0, 1280.0, 1920.0]) {
    testWidgets('navigation fits and switches surfaces at width $width', (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(theme: AppTheme.darkTheme,
        home: const Directionality(textDirection: TextDirection.rtl,
          child: MainShellScreen(screens: [Text('surface-home'), Text('surface-explore'),
            Text('surface-fresh'), Text('surface-library'), Text('surface-profile')]))));
      expect(find.byType(NavigationRail), width >= 900 ? findsOneWidget : findsNothing);
      expect(find.byType(NavigationBar), width < 900 ? findsOneWidget : findsNothing);
      await tester.tap(find.byIcon(Icons.explore_outlined));
      await tester.pumpAndSettle();
      expect(find.text('surface-explore'), findsOneWidget);
      expect(find.text('surface-home'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
