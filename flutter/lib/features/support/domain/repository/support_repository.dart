import '../entities/support_ticket_summary.dart';
import '../entities/support_ticket_thread.dart';

/// قرارداد پشتیبانی: تیکت‌ها و درخواست افزودن عنوان.
abstract class SupportRepository {
  Future<bool> isLoggedIn();

  Future<List<SupportTicketSummary>> loadTickets();

  Future<SupportTicketThread?> loadTicket(int id);

  Future<void> createTicket({
    required String category,
    required String subject,
    required String message,
    String? contact,
  });

  Future<SupportTicketThread?> sendMessage(int ticketId, String message);

  Future<void> createTitleRequest({
    required String name,
    required String type,
    String? imdbId,
    String? notes,
  });
}
