import 'package:filmcase/features/support/domain/entities/support_categories.dart';
import 'package:filmcase/features/support/presentation/pages/new_ticket/controller/cubit/new_ticket_cubit.dart';
import 'package:filmcase/features/support/presentation/pages/new_ticket/controller/cubit/new_ticket_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// فرم ثبت تیکت جدید پشتیبانی.
class NewTicketForm extends StatefulWidget {
  const NewTicketForm({super.key});

  @override
  State<NewTicketForm> createState() => _NewTicketFormState();
}

class _NewTicketFormState extends State<NewTicketForm> {
  final _subject = TextEditingController();
  final _message = TextEditingController();
  final _contact = TextEditingController();

  @override
  void dispose() {
    _subject.dispose();
    _message.dispose();
    _contact.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final ok = await context.read<NewTicketCubit>().submit(
          subject: _subject.text,
          message: _message.text,
          contact: _contact.text,
        );
    if (ok && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<NewTicketCubit>();
    return BlocBuilder<NewTicketCubit, NewTicketState>(
      builder: (context, state) {
        return ListView(padding: const EdgeInsets.all(16), children: [
          if (state.error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(state.error!, style: const TextStyle(color: Colors.redAccent)),
            ),
          DropdownButtonFormField<String>(
            initialValue: state.category,
            decoration: const InputDecoration(labelText: 'دسته‌بندی'),
            items: [
              for (final entry in supportCategories.entries)
                DropdownMenuItem(value: entry.key, child: Text(entry.value)),
            ],
            onChanged: state.busy ? null : (v) => cubit.setCategory(v ?? 'general'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _subject,
            enabled: !state.busy,
            maxLength: 180,
            decoration: const InputDecoration(labelText: 'موضوع', counterText: ''),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _message,
            enabled: !state.busy,
            minLines: 4,
            maxLines: 10,
            maxLength: 4000,
            decoration: const InputDecoration(labelText: 'پیام شما', alignLabelWithHint: true, counterText: ''),
          ),
          if (!state.loggedIn) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _contact,
              enabled: !state.busy,
              decoration: const InputDecoration(labelText: 'ایمیل یا شماره تماس (اختیاری)'),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: state.busy ? null : _submit,
            icon: state.busy
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.send_rounded),
            label: const Text('ارسال به پشتیبانی'),
          ),
        ]);
      },
    );
  }
}
