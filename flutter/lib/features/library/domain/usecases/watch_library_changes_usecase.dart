import 'package:injectable/injectable.dart';

import '../repository/library_repository.dart';

/// جریان تغییرات کتابخانه شخصی.
@lazySingleton
class WatchLibraryChangesUseCase {
  WatchLibraryChangesUseCase(this._repository);

  final LibraryRepository _repository;

  Stream<void> call() => _repository.changes;
}
