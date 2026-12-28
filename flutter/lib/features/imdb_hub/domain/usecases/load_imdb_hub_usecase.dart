import 'package:injectable/injectable.dart';

import '../repository/imdb_hub_repository.dart';

@lazySingleton
class LoadImdbHubUseCase {
  LoadImdbHubUseCase(this._repository);

  final ImdbHubRepository _repository;

  Future<ImdbHubResult> call(int tab, {bool refresh = false}) => _repository.load(tab, refresh: refresh);
}
