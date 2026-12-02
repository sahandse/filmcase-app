import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:filmcase_app/services/api_service.dart';

void main() {
  test('catalog passes query, filters and page to central API', () async {
    final api = ApiService(client: MockClient((request) async {
      expect(request.url.queryParameters['route'], 'catalog');
      expect(request.url.queryParameters['q'], 'عنوان');
      expect(request.url.queryParameters['language'], 'dubbed');
      expect(request.url.queryParameters['page'], '2');
      return http.Response(jsonEncode({'items': [], 'total': 0}), 200);
    }));
    addTearDown(api.close);
    expect(await api.searchCatalog(query: ' عنوان ', language: 'dubbed', page: 2), isEmpty);
  });
  test('server errors do not become an empty successful catalog', () async {
    final api = ApiService(client: MockClient((_) async => http.Response('{}', 503)));
    addTearDown(api.close);
    expect(api.getHomeFeed(), throwsA(isA<http.ClientException>()));
  });
  test('missing detail is distinct from broken response', () async {
    final api = ApiService(client: MockClient((_) async => http.Response('{}', 404)));
    addTearDown(api.close);
    expect(await api.getTitleDetail(999), isNull);
  });
  test('invalid success body is rejected', () async {
    final api = ApiService(client: MockClient((_) async => http.Response('[]', 200)));
    addTearDown(api.close);
    expect(api.searchCatalog(), throwsFormatException);
  });
  test('concurrent identical requests share a call but retries do not cache failures', () async {
    var calls = 0;
    final gate = Completer<http.Response>();
    final api = ApiService(client: MockClient((_) {
      calls++;
      return calls == 1 ? gate.future : Future.value(http.Response('{"items":[]}', 200));
    }));
    addTearDown(api.close);
    final first = api.searchCatalog();
    final second = api.searchCatalog();
    final expectations = Future.wait([
      expectLater(first, throwsA(isA<http.ClientException>())),
      expectLater(second, throwsA(isA<http.ClientException>())),
    ]);
    gate.complete(http.Response('{}', 503));
    await expectations;
    expect(calls, 1);
    expect(await api.searchCatalog(), isEmpty);
    expect(calls, 2);
  });
  test('relative uploaded media resolves against configured API directory', () async {
    final api = ApiService(endpoint: 'https://example.test/filmcase/api.php',
      client: MockClient((_) async => http.Response(jsonEncode({
        'id': 42, 'poster': 'uploads/covers/one.jpg', 'backdrop': 'N/A',
        'groups': {'dubbed': [{'id': 1, 'quality': '720', 'access_mode': 'free',
          'stream_url': 'javascript:bad()', 'download_url': 'https://cdn.example.test/a.mp4'}]},
      }), 200)));
    addTearDown(api.close);
    final item = (await api.getTitleDetail(42))!;
    expect(item.poster, 'https://example.test/filmcase/uploads/covers/one.jpg');
    expect(item.backdrop, isNull);
    expect(item.groups['dubbed']!.first.streamUrl, isNull);
  });
  test('timeout is surfaced and invalid title IDs are rejected', () async {
    final slow = ApiService(timeout: const Duration(milliseconds: 1),
      client: MockClient((_) => Completer<http.Response>().future));
    addTearDown(slow.close);
    await expectLater(slow.searchCatalog(), throwsA(isA<TimeoutException>()));
    final invalid = ApiService(client: MockClient((_) async => http.Response('{"id":null}', 200)));
    addTearDown(invalid.close);
    await expectLater(invalid.getTitleDetail(1), throwsFormatException);
  });

}
