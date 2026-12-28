import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_client.dart';
import '../../core/di/injection_container.dart';
import '../../core/theme/app_theme.dart';
import '../auth/auth_repository.dart';
import '../settings/release_links.dart';

const supportCategories = <String, String>{
  'general': 'عمومی',
  'playback': 'مشکل پخش',
  'account': 'حساب کاربری',
  'payment': 'اشتراک و پرداخت',
  'content': 'محتوا و عنوان‌ها',
  'bug': 'اشکال برنامه',
};

class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  bool _loading = true;
  bool _loggedIn = false;
  String? _error;
  List<Map<String, dynamic>> _tickets = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      _loggedIn = await sl<AuthRepository>().isLoggedIn();
      if (_loggedIn) {
        final resp = await sl<ApiClient>().getRaw('/support/tickets');
        if (!resp.isSuccessful) throw Exception(resp.errorMessage ?? 'دریافت تیکت‌ها ناموفق بود');
        final decoded = jsonDecode(resp.rawBody);
        final data = decoded is Map && decoded['data'] is List ? decoded['data'] as List : const [];
        _tickets = data.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      }
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _openNewTicket() async {
    final created = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => _NewTicketPage(loggedIn: _loggedIn)));
    if (created == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('پشتیبانی'), actions: [
        IconButton(tooltip: 'تازه‌سازی', onPressed: _load, icon: const Icon(Icons.refresh)),
      ]),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openNewTicket,
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        icon: const Icon(Icons.add_comment_outlined),
        label: const Text('تیکت جدید'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 96), children: [
                if (_error != null)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.error_outline, color: Colors.redAccent),
                      title: Text(_error!),
                      trailing: TextButton(onPressed: _load, child: const Text('تلاش مجدد')),
                    ),
                  ),
                if (!_loggedIn)
                  Card(
                    color: AppColors.surface,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('تیکت جدید', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 8),
                        const Text('سوال یا مشکل خود را برای پشتیبانی بفرستید. برای دیدن پاسخ‌ها و پیگیری تیکت‌ها وارد حساب شوید.', style: TextStyle(color: AppColors.muted, height: 1.8)),
                        const SizedBox(height: 12),
                        Row(children: [
                          Expanded(child: FilledButton.icon(onPressed: _openNewTicket, icon: const Icon(Icons.support_agent), label: const Text('ارسال پیام به پشتیبانی'))),
                        ]),
                        const SizedBox(height: 8),
                        TextButton(onPressed: () => context.push('/auth'), child: const Text('ورود به حساب')),
                      ]),
                    ),
                  ),
                if (_loggedIn && _tickets.isEmpty && _error == null)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Column(children: [
                      Icon(Icons.mark_chat_unread_outlined, size: 56, color: AppColors.muted),
                      SizedBox(height: 12),
                      Text('هنوز تیکتی ثبت نکرده‌اید', style: TextStyle(color: AppColors.muted)),
                    ]),
                  ),
                if (_loggedIn)
                  for (final ticket in _tickets) ...[
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.confirmation_number_outlined, color: AppColors.primary),
                        title: Text((ticket['subject'] ?? '').toString(), maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Text('${ticket['category_label'] ?? ''} • ${ticket['status_label'] ?? ''}'),
                        trailing: const Icon(Icons.chevron_left),
                        onTap: () async {
                          await Navigator.of(context).push(MaterialPageRoute(builder: (_) => TicketThreadPage(ticketId: ticket['id'] as int)));
                          _load();
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                const SizedBox(height: 8),
                Center(
                  child: TextButton.icon(
                    onPressed: () => openReleaseLink(context, 'https://new.filmcase.ir'),
                    icon: const Icon(Icons.language, size: 18),
                    label: const Text('رفتن به سایت فیلم کیس'),
                  ),
                ),
              ]),
            ),
    );
  }
}

class _NewTicketPage extends StatefulWidget {
  const _NewTicketPage({required this.loggedIn});
  final bool loggedIn;

  @override
  State<_NewTicketPage> createState() => _NewTicketPageState();
}

class _NewTicketPageState extends State<_NewTicketPage> {
  final _subject = TextEditingController();
  final _message = TextEditingController();
  final _contact = TextEditingController();
  String _category = 'general';
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _subject.dispose();
    _message.dispose();
    _contact.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final subject = _subject.text.trim();
    final message = _message.text.trim();
    if (subject.length < 3) {
      setState(() => _error = 'موضوع را کامل‌تر بنویسید');
      return;
    }
    if (message.length < 5) {
      setState(() => _error = 'متن پیام را کامل‌تر بنویسید');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final body = <String, dynamic>{
        'category': _category,
        'subject': subject,
        'message': message,
        if (!widget.loggedIn && _contact.text.trim().isNotEmpty) 'contact': _contact.text.trim(),
      };
      final resp = await sl<ApiClient>().postRaw('/support/tickets', body: body);
      if (!resp.isSuccessful) {
        String error = resp.errorMessage ?? 'ارسال تیکت ناموفق بود';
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
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تیکت جدید')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(_error!, style: const TextStyle(color: Colors.redAccent)),
          ),
        DropdownButtonFormField<String>(
          initialValue: _category,
          decoration: const InputDecoration(labelText: 'دسته‌بندی'),
          items: [for (final entry in supportCategories.entries) DropdownMenuItem(value: entry.key, child: Text(entry.value))],
          onChanged: _busy ? null : (v) => setState(() => _category = v ?? 'general'),
        ),
        const SizedBox(height: 12),
        TextField(controller: _subject, enabled: !_busy, maxLength: 180, decoration: const InputDecoration(labelText: 'موضوع', counterText: '')),
        const SizedBox(height: 12),
        TextField(controller: _message, enabled: !_busy, minLines: 4, maxLines: 10, maxLength: 4000, decoration: const InputDecoration(labelText: 'پیام شما', alignLabelWithHint: true, counterText: '')),
        if (!widget.loggedIn) ...[
          const SizedBox(height: 12),
          TextField(controller: _contact, enabled: !_busy, decoration: const InputDecoration(labelText: 'ایمیل یا شماره تماس (اختیاری)')),
        ],
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: _busy ? null : _submit,
          icon: _busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.send_rounded),
          label: const Text('ارسال به پشتیبانی'),
        ),
      ]),
    );
  }
}

class TicketThreadPage extends StatefulWidget {
  const TicketThreadPage({super.key, required this.ticketId});
  final int ticketId;

  @override
  State<TicketThreadPage> createState() => _TicketThreadPageState();
}

class _TicketThreadPageState extends State<TicketThreadPage> {
  final _reply = TextEditingController();
  bool _loading = true;
  bool _sending = false;
  String? _error;
  Map<String, dynamic>? _ticket;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _reply.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final resp = await sl<ApiClient>().getRaw('/support/tickets/${widget.ticketId}');
      if (!resp.isSuccessful) throw Exception(resp.errorMessage ?? 'دریافت تیکت ناموفق بود');
      final decoded = jsonDecode(resp.rawBody);
      if (decoded is Map && decoded['data'] is Map) {
        _ticket = Map<String, dynamic>.from(decoded['data'] as Map);
      }
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _send() async {
    final text = _reply.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final resp = await sl<ApiClient>().postRaw('/support/tickets/${widget.ticketId}/messages', body: {'message': text});
      if (!resp.isSuccessful) {
        String error = resp.errorMessage ?? 'ارسال پاسخ ناموفق بود';
        try {
          final decoded = jsonDecode(resp.rawBody);
          if (decoded is Map && decoded['message'] != null) error = decoded['message'].toString();
        } catch (_) {}
        throw Exception(error);
      }
      final decoded = jsonDecode(resp.rawBody);
      if (decoded is Map && decoded['data'] is Map) {
        _ticket = Map<String, dynamic>.from(decoded['data'] as Map);
      }
      _reply.clear();
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  String _formatDate(Object? raw) {
    final date = DateTime.tryParse(raw?.toString() ?? '')?.toLocal();
    if (date == null) return '';
    String two(int v) => v.toString().padLeft(2, '0');
    return '${date.year}/${two(date.month)}/${two(date.day)} ${two(date.hour)}:${two(date.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final ticket = _ticket;
    final messages = ticket?['messages'] is List ? (ticket!['messages'] as List).whereType<Map>().toList() : const <Map>[];
    final closed = ticket?['status'] == 'closed';
    return Scaffold(
      appBar: AppBar(title: Text(ticket?['subject']?.toString() ?? 'تیکت')),
      body: _loading && ticket == null
          ? const Center(child: CircularProgressIndicator())
          : Column(children: [
              if (ticket != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Row(children: [
                    Chip(label: Text((ticket['category_label'] ?? '').toString())),
                    const SizedBox(width: 8),
                    Chip(
                      label: Text((ticket['status_label'] ?? '').toString()),
                      backgroundColor: ticket['status'] == 'answered' ? const Color(0xFF1F3D2B) : (ticket['status'] == 'closed' ? AppColors.surface : const Color(0xFF3D2A00)),
                    ),
                  ]),
                ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(padding: const EdgeInsets.all(16), children: [
                    if (_error != null)
                      Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(_error!, style: const TextStyle(color: Colors.redAccent))),
                    for (final m in messages)
                      Align(
                        alignment: m['is_admin'] == true ? Alignment.centerLeft : Alignment.centerRight,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .8),
                          decoration: BoxDecoration(
                            color: m['is_admin'] == true ? AppColors.surface : AppColors.softPrimary,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(m['is_admin'] == true ? 'پشتیبانی فیلم کیس' : 'شما', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: m['is_admin'] == true ? AppColors.primary : AppColors.muted)),
                            const SizedBox(height: 4),
                            Text((m['body'] ?? '').toString(), style: const TextStyle(height: 1.8)),
                            const SizedBox(height: 4),
                            Text(_formatDate(m['created_at']), style: const TextStyle(fontSize: 10, color: AppColors.muted)),
                          ]),
                        ),
                      ),
                  ]),
                ),
              ),
              if (closed)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('این تیکت بسته شده است.', style: TextStyle(color: AppColors.muted)),
                )
              else
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                    child: Row(children: [
                      Expanded(
                        child: TextField(
                          controller: _reply,
                          enabled: !_sending,
                          minLines: 1,
                          maxLines: 4,
                          decoration: const InputDecoration(hintText: 'پاسخ خود را بنویسید...'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        onPressed: _sending ? null : _send,
                        icon: _sending
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.send_rounded),
                      ),
                    ]),
                  ),
                ),
            ]),
    );
  }
}
