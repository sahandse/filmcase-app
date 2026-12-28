import 'package:filmcase/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// فرم ورود کد شش‌رقمی و دکمه اسکن QR.
class DeviceLinkCodeForm extends StatefulWidget {
  const DeviceLinkCodeForm({
    super.key,
    required this.busy,
    required this.done,
    required this.message,
    required this.onScan,
    required this.onApprove,
  });

  final bool busy;
  final bool done;
  final String? message;
  final Future<String?> Function() onScan;
  final Future<void> Function(String rawCode) onApprove;

  @override
  State<DeviceLinkCodeForm> createState() => _DeviceLinkCodeFormState();
}

class _DeviceLinkCodeFormState extends State<DeviceLinkCodeForm> {
  final TextEditingController _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _scan() async {
    final code = await widget.onScan();
    if (!mounted || code == null) return;
    _code.text = code;
    await widget.onApprove(code);
  }

  @override
  Widget build(BuildContext context) {
    final disabled = widget.busy || widget.done;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      FilledButton.icon(
        onPressed: disabled ? null : _scan,
        style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
        icon: const Icon(Icons.qr_code_scanner),
        label: const Text('اسکن QR با دوربین'),
      ),
      const Padding(
        padding: EdgeInsets.symmetric(vertical: 14),
        child: Row(children: [
          Expanded(child: Divider()),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 10),
            child: Text('یا کد شش‌رقمی', style: TextStyle(color: AppColors.muted)),
          ),
          Expanded(child: Divider()),
        ]),
      ),
      TextField(
        controller: _code,
        enabled: !disabled,
        keyboardType: TextInputType.number,
        maxLength: 6,
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
        style: const TextStyle(fontSize: 28, letterSpacing: 8),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9۰-۹٠-٩]')),
        ],
        decoration: const InputDecoration(labelText: 'کد اتصال'),
        onSubmitted: widget.onApprove,
      ),
      FilledButton(
        onPressed: disabled ? null : () => widget.onApprove(_code.text),
        child: const Text('تأیید اتصال'),
      ),
      if (widget.busy) const LinearProgressIndicator(),
      if (widget.message != null)
        Padding(
          padding: const EdgeInsets.all(12),
          child: Text(widget.message!, textAlign: TextAlign.center),
        ),
    ]);
  }
}
