import 'package:injectable/injectable.dart';

import '../entities/library_snapshot.dart';
import '../repository/library_repository.dart';

/// خواندن محتوای کتابخانه شخصی.
@lazySingleton
class LoadPersonalLibraryUseCase {
  LoadPersonalLibraryUseCase(this._repository);

  final LibraryRepository _repository;

  Future<LibrarySnapshot> call() => _repository.load();
}
