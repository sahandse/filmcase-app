import 'package:injectable/injectable.dart';

import '../entities/support_ticket_summary.dart';
import '../repository/support_repository.dart';

/// دریافت فهرست تیکت‌های پشتیبانی کاربر.
@lazySingleton
class LoadSupportTicketsUseCase {
  LoadSupportTicketsUseCase(this._repository);

  final SupportRepository _repository;

  Future<List<SupportTicketSummary>> call() => _repository.loadTickets();
}
