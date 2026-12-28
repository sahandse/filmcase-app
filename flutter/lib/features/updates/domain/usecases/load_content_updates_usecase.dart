import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:injectable/injectable.dart';

import '../repository/content_updates_repository.dart';

/// دریافت آخرین عناوین بروزرسانی‌شده برای صفحه مرکز بروزرسانی.
@lazySingleton
class LoadContentUpdatesUseCase {
  LoadContentUpdatesUseCase(this._repository);

  final ContentUpdatesRepository _repository;

  Future<List<MediaTitle>> call({int limit = 100}) =>
      _repository.loadUpdates(limit: limit);
}
