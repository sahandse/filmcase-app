import 'package:filmcase/features/family/domain/repository/family_lock_repository.dart';
import 'package:filmcase/features/family/domain/usecases/activate_family_mode_usecase.dart';
import 'package:filmcase/features/family/domain/usecases/deactivate_family_mode_usecase.dart';
import 'package:filmcase/features/family/domain/usecases/is_family_mode_enabled_usecase.dart';
import 'package:filmcase/features/family/presentation/pages/family/controller/cubit/family_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockFamilyLockRepository extends Mock implements FamilyLockRepository {}

void main() {
  late MockFamilyLockRepository repository;
  late FamilyCubit cubit;

  setUp(() {
    repository = MockFamilyLockRepository();
    when(() => repository.isEnabled).thenReturn(false);
    cubit = FamilyCubit(
      IsFamilyModeEnabledUseCase(repository),
      ActivateFamilyModeUseCase(repository),
      DeactivateFamilyModeUseCase(repository),
    );
  });

  tearDown(() async {
    await cubit.close();
  });

  test('init reads enabled state from repository', () {
    when(() => repository.isEnabled).thenReturn(true);

    cubit.init();

    expect(cubit.state.active, isTrue);
  });

  test('submit validates pin and confirmation', () async {
    cubit.init();
    cubit.setPin('12345');
    cubit.setConfirm('12345');

    final ok = await cubit.submit();

    expect(ok, isFalse);
    expect(cubit.state.error, isNotNull);
    verifyNever(() => repository.activate(any()));
  });

  test('submit activates family mode with valid pin pair', () async {
    when(() => repository.activate('123456')).thenAnswer((_) async => true);
    cubit.init();
    cubit.setPin('123456');
    cubit.setConfirm('123456');

    final ok = await cubit.submit();

    expect(ok, isTrue);
    expect(cubit.state.busy, isFalse);
    verify(() => repository.activate('123456')).called(1);
    verifyNever(() => repository.deactivate(any()));
  });

  test('submit deactivates when family mode is active', () async {
    when(() => repository.isEnabled).thenReturn(true);
    when(() => repository.deactivate('654321')).thenAnswer((_) async => false);
    cubit.init();
    cubit.setPin('654321');

    final ok = await cubit.submit();

    expect(ok, isFalse);
    expect(cubit.state.busy, isFalse);
    expect(cubit.state.error, contains('معتبر نیست'));
    verify(() => repository.deactivate('654321')).called(1);
  });

  test('tv keypad moves to confirm after six pin digits and erases back', () {
    cubit.init();
    for (final d in ['1', '2', '3', '4', '5', '6', '7']) {
      cubit.typeDigit(d);
    }

    expect(cubit.state.pin, '123456');
    expect(cubit.state.confirm, '7');
    expect(cubit.state.field, 1);

    cubit.erase();
    cubit.erase();

    expect(cubit.state.confirm, isEmpty);
    expect(cubit.state.field, 0);
    expect(cubit.state.pin, '123456');
  });
}
