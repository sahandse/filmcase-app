import 'package:filmcase/features/support/domain/repository/support_repository.dart';
import 'package:filmcase/features/support/domain/usecases/submit_title_request_usecase.dart';
import 'package:filmcase/features/support/presentation/pages/title_request/controller/cubit/title_request_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockSupportRepository extends Mock implements SupportRepository {}

void main() {
  late MockSupportRepository repository;
  late TitleRequestCubit cubit;

  setUp(() {
    repository = MockSupportRepository();
    cubit = TitleRequestCubit(SubmitTitleRequestUseCase(repository));
  });

  tearDown(() async {
    await cubit.close();
  });

  test('validates name and imdb id', () async {
    expect(await cubit.submit(name: 'a', imdb: '', notes: ''), isFalse);
    expect(cubit.state.error, 'نام فیلم یا سریال را کامل‌تر بنویسید');

    expect(await cubit.submit(name: 'Inception', imdb: '123', notes: ''), isFalse);
    expect(cubit.state.error, 'شناسه IMDb باید مثل tt1234567 باشد یا خالی بماند');
  });

  test('submits trimmed values and lowercased imdb id', () async {
    when(() => repository.createTitleRequest(
          name: any(named: 'name'),
          type: any(named: 'type'),
          imdbId: any(named: 'imdbId'),
          notes: any(named: 'notes'),
        )).thenAnswer((_) async {});
    cubit.setType('series');

    final ok = await cubit.submit(name: '  Breaking Bad ', imdb: ' TT0903747 ', notes: '  ');

    expect(ok, isTrue);
    expect(cubit.state.done, isTrue);
    expect(cubit.state.busy, isFalse);
    verify(() => repository.createTitleRequest(
          name: 'Breaking Bad',
          type: 'series',
          imdbId: 'tt0903747',
          notes: null,
        )).called(1);
  });

  test('API error is shown and done stays false', () async {
    when(() => repository.createTitleRequest(
          name: any(named: 'name'),
          type: any(named: 'type'),
          imdbId: any(named: 'imdbId'),
          notes: any(named: 'notes'),
        )).thenThrow(Exception('ثبت درخواست ناموفق بود'));

    final ok = await cubit.submit(name: 'Inception', imdb: '', notes: '');

    expect(ok, isFalse);
    expect(cubit.state.done, isFalse);
    expect(cubit.state.busy, isFalse);
    expect(cubit.state.error, 'ثبت درخواست ناموفق بود');
  });
}
