import 'dart:convert';

import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:filmcase/features/auth/domain/repository/auth_repository.dart';
import 'package:injectable/injectable.dart';

import '../../domain/entities/support_ticket_summary.dart';
import '../../domain/entities/support_ticket_thread.dart';
import '../../domain/repository/support_repository.dart';
import '../datasources/support_remote_datasource.dart';

/// پیاده‌سازی پشتیبانی با API.
@LazySingleton(as: SupportRepository)
class SupportRepositoryImpl implements SupportRepository {
  SupportRepositoryImpl(this._remote, this._auth);

  final SupportRemoteDataSource _remote;
  final AuthRepository _auth;

  @override
  Future<bool> isLoggedIn() => _auth.isLoggedIn();

  @override
  Future<List<SupportTicketSummary>> loadTickets() async {
    final resp = await _remote.fetchTickets();
    _check(resp, 'دریافت تیکت‌ها ناموفق بود');
    final decoded = jsonDecode(resp.rawBody);
    final data = decoded is Map && decoded['data'] is List ? decoded['data'] as List : const [];
    return data
        .whereType<Map>()
        .map((e) => SupportTicketSummary.fromJson(Map<String, dynamic>.from(e)))
        .toList(growable: false);
  }

  @override
  Future<SupportTicketThread?> loadTicket(int id) async {
    final resp = await _remote.fetchTicket(id);
    _check(resp, 'دریافت تیکت ناموفق بود');
    return _threadFrom(resp);
  }

  @override
  Future<void> createTicket({
    required String category,
    required String subject,
    required String message,
    String? contact,
  }) async {
    final body = <String, dynamic>{
      'category': category,
      'subject': subject,
      'message': message,
      if (contact != null && contact.isNotEmpty) 'contact': contact,
    };
    final resp = await _remote.createTicket(body);
    _check(resp, 'ارسال تیکت ناموفق بود');
  }

  @override
  Future<SupportTicketThread?> sendMessage(int ticketId, String message) async {
    final resp = await _remote.sendMessage(ticketId, message);
    _check(resp, 'ارسال پاسخ ناموفق بود');
    return _threadFrom(resp);
  }

  @override
  Future<void> createTitleRequest({
    required String name,
    required String type,
    String? imdbId,
    String? notes,
  }) async {
    final body = <String, dynamic>{
      'name': name,
      'type': type,
      if (imdbId != null && imdbId.isNotEmpty) 'imdb_id': imdbId,
      if (notes != null && notes.isNotEmpty) 'notes': notes,
    };
    final resp = await _remote.createTitleRequest(body);
    _check(resp, 'ثبت درخواست ناموفق بود');
  }

  SupportTicketThread? _threadFrom(RawApiResponse resp) {
    final decoded = jsonDecode(resp.rawBody);
    if (decoded is Map && decoded['data'] is Map) {
      return SupportTicketThread.fromJson(Map<String, dynamic>.from(decoded['data'] as Map));
    }
    return null;
  }

  void _check(RawApiResponse resp, String fallback) {
    if (resp.isSuccessful) return;
    String error = resp.errorMessage ?? fallback;
    try {
      final decoded = jsonDecode(resp.rawBody);
      if (decoded is Map && decoded['message'] != null) error = decoded['message'].toString();
      if (decoded is Map && decoded['errors'] is Map) {
        final first = (decoded['errors'] as Map).values.first;
        if (first is List && first.isNotEmpty) error = first.first.toString();
      }
    } catch (_) {}
    throw Exception(error);
  }
}
