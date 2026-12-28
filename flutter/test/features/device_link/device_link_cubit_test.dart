import 'package:filmcase/features/device_link/domain/repository/device_link_repository.dart';
import 'package:filmcase/features/device_link/domain/usecases/approve_device_login_usecase.dart';
import 'package:filmcase/features/device_link/domain/usecases/check_device_link_login_usecase.dart';
import 'package:filmcase/features/device_link/presentation/pages/device_link/controller/cubit/device_link_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockDeviceLinkRepository extends Mock implements DeviceLinkRepository {}

void main() {
  late MockDeviceLinkRepository repository;
  late DeviceLinkCubit cubit;

  setUp(() {
    repository = MockDeviceLinkRepository();
    cubit = DeviceLinkCubit(
      CheckDeviceLinkLoginUseCase(repository),
      ApproveDeviceLoginUseCase(repository),
    );
  });

  tearDown(() async {
    await cubit.close();
  });

  test('checkLogin stores the signed-in state', () async {
    when(() => repository.isLoggedIn()).thenAnswer((_) async => true);

    await cubit.checkLogin();

    expect(cubit.state.checking, isFalse);
    expect(cubit.state.loggedIn, isTrue);
  });

  test('approve success sets done and confirmation message', () async {
    when(() => repository.approve('123456')).thenAnswer((_) async {});

    await cubit.approve('123456');

    expect(cubit.state.done, isTrue);
    expect(cubit.state.busy, isFalse);
    expect(cubit.state.message, 'ورود تأیید شد. به وب‌سایت یا تلویزیون برگردید.');
  });

  test('approve failure shows the error message and clears busy', () async {
    when(() => repository.approve('123456'))
        .thenThrow(Exception('کد اتصال یافت نشد'));

    await cubit.approve('123456');

    expect(cubit.state.done, isFalse);
    expect(cubit.state.busy, isFalse);
    expect(cubit.state.message, 'کد اتصال یافت نشد');
  });
}
