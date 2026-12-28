import 'package:injectable/injectable.dart';

import '../repository/detail_repository.dart';

@lazySingleton
class LoadDetailUseCase {
  LoadDetailUseCase(this._repository);

  final DetailRepository _repository;

  Future<Map<String, dynamic>> call(String slug) => _repository.fetchDetail(slug);
}
