import 'package:injectable/injectable.dart';

import '../repository/device_link_repository.dart';

/// بررسی ورود کاربر برای تأیید اتصال دستگاه.
@lazySingleton
class CheckDeviceLinkLoginUseCase {
  CheckDeviceLinkLoginUseCase(this._repository);

  final DeviceLinkRepository _repository;

  Future<bool> call() => _repository.isLoggedIn();
}
