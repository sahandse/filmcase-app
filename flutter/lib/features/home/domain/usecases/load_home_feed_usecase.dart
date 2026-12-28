import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:injectable/injectable.dart';

import '../repository/home_repository.dart';

@lazySingleton
class LoadHomeFeedUseCase {
  LoadHomeFeedUseCase(this._repository);

  final HomeRepository _repository;

  Future<HomeFeed> call() => _repository.fetchFeed();
}
