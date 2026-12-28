import 'package:injectable/injectable.dart';

import '../repository/support_repository.dart';

/// بررسی ورود کاربر برای بخش پشتیبانی.
@lazySingleton
class IsSupportLoggedInUseCase {
  IsSupportLoggedInUseCase(this._repository);

  final SupportRepository _repository;

  Future<bool> call() => _repository.isLoggedIn();
}
