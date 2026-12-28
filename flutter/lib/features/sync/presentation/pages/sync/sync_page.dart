import 'package:filmcase/core/di/injection_container.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'controller/cubit/sync_cubit.dart';
import 'sync_view.dart';

/// پوسته صفحه همگام‌سازی.
class SyncPage extends StatelessWidget {
  const SyncPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<SyncCubit>()..loadLocalCount(),
      child: const SyncView(),
    );
  }
}
