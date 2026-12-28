import 'package:injectable/injectable.dart';

import '../../domain/repository/device_link_repository.dart';
import '../datasources/device_link_remote_datasource.dart';

/// پیاده‌سازی ورود آسان روی سرویس اتصال دستگاه.
@LazySingleton(as: DeviceLinkRepository)
class DeviceLinkRepositoryImpl implements DeviceLinkRepository {
  DeviceLinkRepositoryImpl(this._remote);

  final DeviceLinkRemoteDataSource _remote;

  @override
  Future<bool> isLoggedIn() => _remote.isLoggedIn();

  @override
  Future<void> approve(String code) async {
    final result = await _remote.approve(code);
    if (result['status'] != 'approved') throw Exception('اتصال تأیید نشد');
  }
}
