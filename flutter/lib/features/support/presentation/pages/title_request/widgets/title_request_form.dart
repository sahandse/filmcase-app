import 'package:filmcase/core/theme/app_theme.dart';
import 'package:filmcase/features/support/presentation/pages/title_request/controller/cubit/title_request_cubit.dart';
import 'package:filmcase/features/support/presentation/pages/title_request/controller/cubit/title_request_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// فرم درخواست افزودن فیلم یا سریال به فیلم کیس.
class TitleRequestForm extends StatefulWidget {
  const TitleRequestForm({super.key});

  @override
  State<TitleRequestForm> createState() => _TitleRequestFormState();
}

class _TitleRequestFormState extends State<TitleRequestForm> {
  final _name = TextEditingController();
  final _imdb = TextEditingController();
  final _notes = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _imdb.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final cubit = context.read<TitleRequestCubit>();
    final ok = await cubit.submit(name: _name.text, imdb: _imdb.text, notes: _notes.text);
    if (ok && mounted) {
      _name.clear();
      _imdb.clear();
      _notes.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<TitleRequestCubit>();
    return BlocBuilder<TitleRequestCubit, TitleRequestState>(
      builder: (context, state) {
        return ListView(padding: const EdgeInsets.all(16), children: [
          if (state.done)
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
          if (state.error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(state.error!, style: const TextStyle(color: Colors.redAccent)),
            ),
          const SizedBox(height: 4),
          const Text(
            'اگر فیلم یا سریالی در فیلم کیس نبود، اینجا به ما بگویید تا اضافه شود.',
            style: TextStyle(color: AppColors.muted, height: 1.8),
          ),
          const SizedBox(height: 16),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'movie', label: Text('فیلم')),
              ButtonSegment(value: 'series', label: Text('سریال')),
            ],
            selected: {state.type},
            showSelectedIcon: false,
            onSelectionChanged: state.busy ? null : (v) => cubit.setType(v.first),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _name,
            enabled: !state.busy,
            maxLength: 160,
            decoration: const InputDecoration(labelText: 'نام فیلم یا سریال', counterText: ''),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _imdb,
            enabled: !state.busy,
            textDirection: TextDirection.ltr,
            maxLength: 32,
            decoration: const InputDecoration(labelText: 'شناسه IMDb (اختیاری)', hintText: 'tt1234567', counterText: ''),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _notes,
            enabled: !state.busy,
            minLines: 3,
            maxLines: 6,
            maxLength: 1000,
            decoration: const InputDecoration(labelText: 'توضیح (اختیاری)', alignLabelWithHint: true, counterText: ''),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: state.busy ? null : _submit,
            icon: state.busy
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.send_rounded),
            label: const Text('ثبت درخواست'),
          ),
        ]);
      },
    );
  }
}
