import 'package:injectable/injectable.dart';

import '../entities/support_ticket_thread.dart';
import '../repository/support_repository.dart';

/// دریافت جزئیات و پیام‌های یک تیکت پشتیبانی.
@lazySingleton
class LoadTicketThreadUseCase {
  LoadTicketThreadUseCase(this._repository);

  final SupportRepository _repository;

  Future<SupportTicketThread?> call(int ticketId) => _repository.loadTicket(ticketId);
}
