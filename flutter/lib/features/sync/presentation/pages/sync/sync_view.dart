import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'controller/cubit/sync_cubit.dart';
import 'controller/cubit/sync_state.dart';
import 'widgets/sync_count_card.dart';
import 'widgets/sync_intro.dart';
import 'widgets/sync_progress_section.dart';

/// نمای صفحه همگام‌سازی.
class SyncView extends StatelessWidget {
  const SyncView({super.key});

  Future<void> _confirmProgress(
    BuildContext context, {
    required bool upload,
  }) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('همگام‌سازی ادامه تماشا'),
        content: Text(
          upload
              ? 'موقعیت پخش عنوان‌های موجود در این دستگاه به حساب فعلی ارسال می‌شود. فقط در صورت استفاده از حساب شخصی خود تأیید کنید.'
              : 'موقعیت پخش از حساب فعلی دریافت می‌شود. موقعیت‌های موجود در دستگاه حفظ خواهند شد.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('تأیید'),
          ),
        ],
      ),
    );
    if (!context.mounted || confirm != true) return;
    await context.read<SyncCubit>().syncProgress(upload: upload);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SyncCubit>();
    return BlocBuilder<SyncCubit, SyncState>(
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(title: const Text('همگام‌سازی')),
          body: ListView(padding: const EdgeInsets.all(20), children: [
            const SyncIntro(),
            SyncCountCard(
              icon: Icons.bookmarks_outlined,
              label: 'عنوان‌های ذخیره‌شده در دستگاه',
              count: state.localCount,
            ),
            if (state.remoteCount != null)
              SyncCountCard(
                icon: Icons.cloud_done_outlined,
                label: 'عنوان‌های سرور',
                count: state.remoteCount!,
              ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: state.busy ? null : () => cubit.syncWatchlist(upload: true),
              icon: const Icon(Icons.sync),
              label: const Text('ادغام و همگام‌سازی با سرور'),
            ),
            OutlinedButton.icon(
              onPressed: state.busy ? null : () => cubit.syncWatchlist(upload: false),
              icon: const Icon(Icons.cloud_download_outlined),
              label: const Text('دریافت از سرور'),
            ),
            SyncProgressSection(
              busy: state.busy,
              progressCount: state.progressCount,
              onUpload: () => _confirmProgress(context, upload: true),
              onDownload: () => _confirmProgress(context, upload: false),
            ),
            if (state.busy) const LinearProgressIndicator(),
            if (state.message != null)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(state.message!, textAlign: TextAlign.center),
              ),
          ]),
        );
      },
    );
  }
}
