import 'package:injectable/injectable.dart';

import '../repository/device_link_repository.dart';

/// تأیید کد ورود دستگاه.
@lazySingleton
class ApproveDeviceLoginUseCase {
  ApproveDeviceLoginUseCase(this._repository);

  final DeviceLinkRepository _repository;

  Future<void> call(String code) => _repository.approve(code);
}
