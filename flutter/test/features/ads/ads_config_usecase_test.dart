import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:filmcase/features/ads/domain/repository/ads_config_repository.dart';
import 'package:filmcase/features/ads/domain/usecases/load_ads_config_usecase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAdsConfigRepository extends Mock implements AdsConfigRepository {}

void main() {
  late MockAdsConfigRepository repository;
  late LoadAdsConfigUseCase usecase;

  setUp(() {
    repository = MockAdsConfigRepository();
    usecase = LoadAdsConfigUseCase(repository);
  });

  test('calls repository and returns response', () async {
    final response = RawApiResponse(endpoint: '/ads/config', requestUrl: '', statusCode: 200, durationMs: 0, rawBody: '{}', prettyBody: '');
    when(() => repository.fetchConfig('android')).thenAnswer((_) async => response);
    final result = await usecase('android');
    expect(result.statusCode, 200);
    verify(() => repository.fetchConfig('android')).called(1);
  });
}
