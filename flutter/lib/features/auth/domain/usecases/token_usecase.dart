import 'package:filmcase/features/auth/domain/repository/auth_repository.dart';
import 'package:injectable/injectable.dart';

/// خواندن توکن ذخیره‌شده.
@lazySingleton
class TokenUseCase {
  TokenUseCase(this._repository);

  final AuthRepository _repository;

  Future<String?> call() => _repository.token();
}
