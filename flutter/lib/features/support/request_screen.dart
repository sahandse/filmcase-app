import 'dart:convert';

import 'package:flutter/material.dart';

import '../../core/api/api_client.dart';
import '../../core/di/injection_container.dart';
import '../../core/theme/app_theme.dart';

/// In-app form for asking the panel to add a movie or series.
class TitleRequestScreen extends StatefulWidget {
  const TitleRequestScreen({super.key});

  @override
  State<TitleRequestScreen> createState() => _TitleRequestScreenState();
}

class _TitleRequestScreenState extends State<TitleRequestScreen> {
  final _name = TextEditingController();
  final _imdb = TextEditingController();
  final _notes = TextEditingController();
  String _type = 'movie';
  bool _busy = false;
  bool _done = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _imdb.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _name.text.trim();
    if (name.length < 2) {
      setState(() => _error = 'نام فیلم یا سریال را کامل‌تر بنویسید');
      return;
    }
    final imdb = _imdb.text.trim();
    if (imdb.isNotEmpty && !RegExp(r'^tt\d{5,10}$', caseSensitive: false).hasMatch(imdb)) {
      setState(() => _error = 'شناسه IMDb باید مثل tt1234567 باشد یا خالی بماند');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final resp = await sl<ApiClient>().postRaw('/requests', body: {
        'name': name,
        'type': _type,
        if (imdb.isNotEmpty) 'imdb_id': imdb.toLowerCase(),
        if (_notes.text.trim().isNotEmpty) 'notes': _notes.text.trim(),
      });
      if (!resp.isSuccessful) {
        String error = resp.errorMessage ?? 'ثبت درخواست ناموفق بود';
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
      setState(() {
        _done = true;
        _name.clear();
        _imdb.clear();
        _notes.clear();
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('درخواست فیلم و سریال')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (_done)
          Card(
            color: AppColors.softPrimary,
            child: const Padding(
              padding: EdgeInsets.all(14),
              child: Row(children: [
                Icon(Icons.check_circle_outline, color: AppColors.primary),
                SizedBox(width: 10),
                Expanded(child: Text('درخواست شما ثبت شد و توسط مدیریت بررسی می‌شود.')),
              ]),
            ),
          ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(_error!, style: const TextStyle(color: Colors.redAccent)),
          ),
        const SizedBox(height: 4),
        const Text('اگر فیلم یا سریالی در فیلم کیس نبود، اینجا به ما بگویید تا اضافه شود.', style: TextStyle(color: AppColors.muted, height: 1.8)),
        const SizedBox(height: 16),
        SegmentedButton<String>(
          segments: const [ButtonSegment(value: 'movie', label: Text('فیلم')), ButtonSegment(value: 'series', label: Text('سریال'))],
          selected: {_type},
          showSelectedIcon: false,
          onSelectionChanged: _busy ? null : (v) => setState(() => _type = v.first),
        ),
        const SizedBox(height: 14),
        TextField(controller: _name, enabled: !_busy, maxLength: 160, decoration: const InputDecoration(labelText: 'نام فیلم یا سریال', counterText: '')),
        const SizedBox(height: 12),
        TextField(controller: _imdb, enabled: !_busy, textDirection: TextDirection.ltr, maxLength: 32, decoration: const InputDecoration(labelText: 'شناسه IMDb (اختیاری)', hintText: 'tt1234567', counterText: '')),
        const SizedBox(height: 12),
        TextField(controller: _notes, enabled: !_busy, minLines: 3, maxLines: 6, maxLength: 1000, decoration: const InputDecoration(labelText: 'توضیح (اختیاری)', alignLabelWithHint: true, counterText: '')),
        const SizedBox(height: 18),
        FilledButton.icon(
          onPressed: _busy ? null : _submit,
          icon: _busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.send_rounded),
          label: const Text('ثبت درخواست'),
        ),
      ]),
    );
  }
}
