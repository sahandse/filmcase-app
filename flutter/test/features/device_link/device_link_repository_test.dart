import 'package:filmcase/features/device_link/data/datasources/device_link_remote_datasource.dart';
import 'package:filmcase/features/device_link/data/repositories/device_link_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockDeviceLinkRemoteDataSource extends Mock
    implements DeviceLinkRemoteDataSource {}

void main() {
  late MockDeviceLinkRemoteDataSource remote;
  late DeviceLinkRepositoryImpl repository;

  setUp(() {
    remote = MockDeviceLinkRemoteDataSource();
    repository = DeviceLinkRepositoryImpl(remote);
  });

  test('approve accepts only the approved status', () async {
    when(() => remote.approve('123456'))
        .thenAnswer((_) async => {'status': 'approved'});

    await expectLater(repository.approve('123456'), completes);
  });

  test('approve throws when the server does not approve', () async {
    when(() => remote.approve('123456'))
        .thenAnswer((_) async => {'status': 'pending'});

    await expectLater(
      repository.approve('123456'),
      throwsA(isA<Exception>().having(
        (e) => e.toString(),
        'message',
        contains('اتصال تأیید نشد'),
      )),
    );
  });
}
