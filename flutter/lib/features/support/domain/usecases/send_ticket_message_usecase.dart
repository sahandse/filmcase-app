import 'package:injectable/injectable.dart';

import '../entities/support_ticket_thread.dart';
import '../repository/support_repository.dart';

/// ارسال پاسخ کاربر در یک تیکت پشتیبانی.
@lazySingleton
class SendTicketMessageUseCase {
  SendTicketMessageUseCase(this._repository);

  final SupportRepository _repository;

  Future<SupportTicketThread?> call(int ticketId, String message) =>
      _repository.sendMessage(ticketId, message);
}
