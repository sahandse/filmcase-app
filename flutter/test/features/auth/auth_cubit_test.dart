import 'package:filmcase/features/auth/domain/entities/auth_user.dart';
import 'package:filmcase/features/auth/domain/repository/auth_repository.dart';
import 'package:filmcase/features/auth/domain/usecases/login_usecase.dart';
import 'package:filmcase/features/auth/domain/usecases/register_usecase.dart';
import 'package:filmcase/features/auth/domain/usecases/start_sms_usecase.dart';
import 'package:filmcase/features/auth/domain/usecases/verify_sms_usecase.dart';
import 'package:filmcase/features/auth/presentation/pages/auth/controller/cubit/auth_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late MockAuthRepository repository;
  late AuthCubit cubit;

  setUp(() {
    repository = MockAuthRepository();
    cubit = AuthCubit(
      LoginUseCase(repository),
      RegisterUseCase(repository),
      StartSmsUseCase(repository),
      VerifySmsUseCase(repository),
    );
  });

  tearDown(() async {
    await cubit.close();
  });

  test('login success clears loading and returns true', () async {
    when(() => repository.login('a@b.com', 'secret123')).thenAnswer(
      (_) async => AuthUser(id: 1, name: 'Ali', email: 'a@b.com'),
    );

    final ok = await cubit.submit(email: 'a@b.com', password: 'secret123');

    expect(ok, isTrue);
    expect(cubit.state.loading, isFalse);
    expect(cubit.state.error, isNull);
  });

  test('login failure stores error without exception prefix', () async {
    when(() => repository.login(any(), any())).thenThrow(Exception('ورود ناموفق بود'));

    final ok = await cubit.submit(email: 'a@b.com', password: 'bad');

    expect(ok, isFalse);
    expect(cubit.state.loading, isFalse);
    expect(cubit.state.error, 'ورود ناموفق بود');
  });

  test('sendSms empty phone sets smsError', () async {
    await cubit.sendSms('   ');

    expect(cubit.state.smsError, 'شماره تلفن را وارد کنید');
    verifyNever(() => repository.startSms(any()));
  });

  test('sendSms success sets smsSent and fallback code', () async {
    when(() => repository.startSms('0912')).thenAnswer(
      (_) async => SmsStart(fallbackCode: '123456', delivered: false),
    );

    await cubit.sendSms('0912');

    expect(cubit.state.smsLoading, isFalse);
    expect(cubit.state.smsSent, isTrue);
    expect(cubit.state.smsFallbackCode, '123456');
  });

  test('sendSms delivered by sms (no fallback code) enables code entry', () async {
    when(() => repository.startSms('0912')).thenAnswer(
      (_) async => SmsStart(fallbackCode: '', delivered: true),
    );

    await cubit.sendSms('0912');

    expect(cubit.state.smsLoading, isFalse);
    expect(cubit.state.smsSent, isTrue);
    expect(cubit.state.smsFallbackCode, isNull);
    expect(cubit.state.smsError, isNull);
  });

  test('sendSms with neither delivery nor fallback code shows a clear error', () async {
    when(() => repository.startSms('0912')).thenAnswer(
      (_) async => const SmsStart(fallbackCode: '', delivered: false),
    );

    await cubit.sendSms('0912');

    expect(cubit.state.smsLoading, isFalse);
    expect(cubit.state.smsSent, isFalse);
    expect(
      cubit.state.smsError,
      'کد پیامک ارسال نشد؛ شماره را بررسی کنید و دوباره تلاش کنید.',
    );
  });

  test('verifySms success returns true', () async {
    when(() => repository.verifySms('0912', '123456')).thenAnswer(
      (_) async => AuthUser(id: 2, name: 'Sara', email: ''),
    );

    final ok = await cubit.verifySms('0912', '123456');

    expect(ok, isTrue);
    expect(cubit.state.smsLoading, isFalse);
    expect(cubit.state.smsError, isNull);
  });

  test('toggleSmsMode flips state', () {
    expect(cubit.state.smsMode, isFalse);
    cubit.toggleSmsMode();
    expect(cubit.state.smsMode, isTrue);
  });
}
