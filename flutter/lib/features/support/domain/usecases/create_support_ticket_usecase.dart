import 'package:injectable/injectable.dart';

import '../repository/support_repository.dart';

/// ثبت یک تیکت جدید پشتیبانی.
@lazySingleton
class CreateSupportTicketUseCase {
  CreateSupportTicketUseCase(this._repository);

  final SupportRepository _repository;

  Future<void> call({
    required String category,
    required String subject,
    required String message,
    String? contact,
  }) {
    return _repository.createTicket(
      category: category,
      subject: subject,
      message: message,
      contact: contact,
    );
  }
}
