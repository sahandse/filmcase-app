import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:filmcase_app/screens/fresh_screen.dart';
import 'package:filmcase_app/services/api_service.dart';
void main() {
  testWidgets('fresh sections use central routes and retain results on revisit', (tester) async {
    final requests = <String>[];
    final api = ApiService(client: MockClient((req) async {
      final route = req.url.queryParameters['route']!;
      requests.add(route);
      if (route == 'news') { return http.Response(jsonEncode({'ok': true, 'items': [
        {'title': 'Source article', 'link': 'https://example.test/article'}]}), 200); }
      return http.Response('{"items":[]}', 200);
    }));
    addTearDown(api.close);
    await tester.pumpWidget(MaterialApp(home: FreshScreen(api: api)));
    await tester.pumpAndSettle();
    expect(find.text('اطلاعاتی برای نمایش موجود نیست.'), findsOneWidget);
    await tester.ensureVisible(find.text('اخبار سینما'));
    await tester.tap(find.text('اخبار سینما'));
    await tester.pumpAndSettle();
    expect(find.text('Source article'), findsOneWidget);
    expect(requests, ['catalog', 'news']);
    await tester.ensureVisible(find.text('آخرین آثار'));
    await tester.tap(find.text('آخرین آثار'));
    await tester.pumpAndSettle();
    expect(requests.length, 2);
  });
  testWidgets('upstream failure provides retry instead of invented news', (tester) async {
    var calls = 0;
    final api = ApiService(client: MockClient((_) async =>
      http.Response(++calls == 1 ? '{}' : '{"items":[]}', calls == 1 ? 503 : 200)));
    addTearDown(api.close);
    await tester.pumpWidget(MaterialApp(home: FreshScreen(api: api)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('دریافت ناموفق؛ تلاش دوباره'));
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(find.text('اطلاعاتی برای نمایش موجود نیست.'), findsOneWidget);
  });
}
