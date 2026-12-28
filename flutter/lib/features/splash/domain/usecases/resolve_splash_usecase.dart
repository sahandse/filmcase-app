import 'package:injectable/injectable.dart';

import '../entities/splash_result.dart';
import '../repository/splash_repository.dart';

/// تعیین نتیجه شروع برنامه بر اساس تنظیمات سرور.
@lazySingleton
class ResolveSplashUseCase {
  ResolveSplashUseCase(this._repository);

  final SplashRepository _repository;

  Future<SplashResult> call() => _repository.resolve();
}
