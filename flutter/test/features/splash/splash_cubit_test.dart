import 'package:filmcase/features/splash/domain/entities/splash_result.dart';
import 'package:filmcase/features/splash/domain/repository/splash_repository.dart';
import 'package:filmcase/features/splash/domain/usecases/resolve_splash_usecase.dart';
import 'package:filmcase/features/splash/presentation/pages/splash/controller/cubit/splash_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockSplashRepository extends Mock implements SplashRepository {}

void main() {
  late MockSplashRepository repository;
  late SplashCubit cubit;

  setUp(() {
    repository = MockSplashRepository();
    cubit = SplashCubit(ResolveSplashUseCase(repository));
  });

  tearDown(() async {
    await cubit.close();
  });

  test('ready result marks the splash as ready', () async {
    when(() => repository.resolve())
        .thenAnswer((_) async => const SplashResult.ready());

    await cubit.bootstrap();

    expect(cubit.state.ready, isTrue);
    expect(cubit.state.error, isNull);
  });

  test('blocked result shows message and update url', () async {
    when(() => repository.resolve()).thenAnswer(
      (_) async => const SplashResult(
        decision: SplashDecision.blocked,
        message: 'به‌روزرسانی لازم است',
        updateUrl: 'https://example.test/app.apk',
      ),
    );

    await cubit.bootstrap();

    expect(cubit.state.ready, isFalse);
    expect(cubit.state.updateRequired, isTrue);
    expect(cubit.state.error, 'به‌روزرسانی لازم است');
    expect(cubit.state.updateUrl, 'https://example.test/app.apk');
  });

  test('error result shows the generic config error', () async {
    when(() => repository.resolve()).thenThrow(Exception('network'));

    await cubit.bootstrap();

    expect(cubit.state.error, 'خطا در دریافت تنظیمات اپلیکیشن');
    expect(cubit.state.ready, isFalse);
  });
}
