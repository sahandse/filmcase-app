import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:injectable/injectable.dart';

import '../repository/reels_repository.dart';

/// بارگذاری تیزرها.
@lazySingleton
class LoadReelsUseCase {
  LoadReelsUseCase(this._repository);

  final ReelsRepository _repository;

  Future<List<MediaTitle>> call() => _repository.load();
}
