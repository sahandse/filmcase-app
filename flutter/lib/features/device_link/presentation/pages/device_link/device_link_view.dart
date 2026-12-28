import 'package:filmcase/core/di/injection_container.dart';
import 'package:filmcase/core/theme/app_theme.dart';
import 'package:filmcase/features/device_link/domain/usecases/extract_device_code_usecase.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'controller/cubit/device_link_cubit.dart';
import 'controller/cubit/device_link_state.dart';
import 'widgets/device_link_code_form.dart';
import 'widgets/device_link_header.dart';
import 'widgets/device_link_login_prompt.dart';
import 'widgets/device_link_scanner_sheet.dart';

/// نمای صفحه ورود آسان.
class DeviceLinkView extends StatelessWidget {
  const DeviceLinkView({super.key});

  Future<void> _loginFirst(BuildContext context) async {
    final cubit = context.read<DeviceLinkCubit>();
    await context.push('/auth');
    if (!context.mounted) return;
    await cubit.recheckAfterAuth();
  }

  Future<String?> _openScanner(BuildContext context) async {
    final extract = sl<ExtractDeviceCodeUseCase>();
    String? detected;
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => DeviceLinkScannerSheet(
        extractCode: extract.call,
        onDetected: (code) {
          if (detected != null) return;
          detected = code;
          Navigator.pop(ctx, code);
        },
      ),
    );
  }

  Future<void> _approve(BuildContext context, String rawCode) async {
    final cubit = context.read<DeviceLinkCubit>();
    if (cubit.state.busy || cubit.state.done) return;
    if (!cubit.state.loggedIn) {
      cubit.showMessage('ابتدا وارد حساب خود شوید');
      return;
    }
    final code = sl<ExtractDeviceCodeUseCase>().normalize(rawCode);
    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      cubit.showMessage('کد شش‌رقمی وارد کنید');
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تأیید ورود'),
        content: const Text(
          'فقط کدی را تأیید کنید که همین حالا روی وب‌سایت یا تلویزیون خودتان نمایش داده شده است. این کار به آن دستگاه اجازه ورود به حساب شما را می‌دهد.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('تأیید اتصال'),
          ),
        ],
      ),
    );
    if (!context.mounted || ok != true) return;
    await cubit.approve(code);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DeviceLinkCubit, DeviceLinkState>(
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(title: const Text('ورود آسان')),
          body: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        DeviceLinkHeader(done: state.done),
                        if (state.checking)
                          const Center(child: CircularProgressIndicator())
                        else if (!state.loggedIn)
                          DeviceLinkLoginPrompt(
                            message: state.message,
                            onLogin: () => _loginFirst(context),
                          )
                        else
                          DeviceLinkCodeForm(
                            busy: state.busy,
                            done: state.done,
                            message: state.message,
                            onScan: () => _openScanner(context),
                            onApprove: (code) => _approve(context, code),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
