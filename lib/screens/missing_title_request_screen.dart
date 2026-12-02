import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class MissingTitleRequestScreen extends StatefulWidget {
  final ApiService? api;
  const MissingTitleRequestScreen({super.key, this.api});

  @override
  State<MissingTitleRequestScreen> createState() => _MissingTitleRequestScreenState();
}

class _MissingTitleRequestScreenState extends State<MissingTitleRequestScreen> {
  late final ApiService _api = widget.api ?? ApiService();
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _noteController = TextEditingController();
  String _kind = 'any';
  bool _submitting = false;
  String? _message;
  bool _success = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _noteController.dispose();
    if (widget.api == null) _api.close();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _message = null;
    });
    try {
      await _api.submitTitleRequest(
        name: _nameController.text.trim(),
        kind: _kind,
        email: _emailController.text.trim().isEmpty ? null : _emailController.text.trim(),
        note: _noteController.text.trim().isEmpty ? null : _noteController.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _success = true;
        _message = 'درخواست شما ثبت شد. به زودی بررسی خواهد شد.';
        _nameController.clear();
        _noteController.clear();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _success = false;
        _message = e.toString();
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('درخواست عنوان گم‌شده')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'عنوانی را که در فیلم‌کیس پیدا نکردید، به ما اطلاع دهید.',
                style: TextStyle(fontFamily: AppTheme.fontFamily, fontSize: 14),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'نام عنوان', border: OutlineInputBorder()),
                validator: (v) => (v == null || v.trim().length < 2) ? 'نام عنوان الزامی است.' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _kind,
                decoration: const InputDecoration(labelText: 'نوع', border: OutlineInputBorder()),
                items: const [
                  DropdownMenuItem(value: 'any', child: Text('مهم نیست')),
                  DropdownMenuItem(value: 'movie', child: Text('فیلم')),
                  DropdownMenuItem(value: 'series', child: Text('سریال')),
                ],
                onChanged: (v) => setState(() => _kind = v ?? 'any'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _emailController,
                decoration: const InputDecoration(labelText: 'ایمیل (اختیاری)', border: OutlineInputBorder()),
                keyboardType: TextInputType.emailAddress,
                validator: (v) {
                  final value = v?.trim() ?? '';
                  if (value.isEmpty) return null;
                  final valid = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value);
                  return valid ? null : 'ایمیل واردشده معتبر نیست.';
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _noteController,
                decoration: const InputDecoration(labelText: 'توضیح (اختیاری)', border: OutlineInputBorder()),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              if (_message != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    _message!,
                    style: TextStyle(
                      color: _success ? Colors.green : Colors.red,
                      fontFamily: AppTheme.fontFamily,
                    ),
                  ),
                ),
              FilledButton(
                onPressed: _submitting ? null : _submit,
                child: _submitting
                    ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('ارسال درخواست'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
