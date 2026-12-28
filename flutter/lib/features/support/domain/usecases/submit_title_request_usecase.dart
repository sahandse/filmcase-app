import 'package:injectable/injectable.dart';

import '../repository/support_repository.dart';

/// ثبت درخواست افزودن فیلم یا سریال به فیلم کیس.
@lazySingleton
class SubmitTitleRequestUseCase {
  SubmitTitleRequestUseCase(this._repository);

  final SupportRepository _repository;

  Future<void> call({
    required String name,
    required String type,
    String? imdbId,
    String? notes,
  }) {
    return _repository.createTitleRequest(
      name: name,
      type: type,
      imdbId: imdbId,
      notes: notes,
    );
  }
}
