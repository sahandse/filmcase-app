import 'package:filmcase/core/di/injection_container.dart';
import 'package:filmcase/features/support/presentation/pages/support/controller/cubit/support_cubit.dart';
import 'package:filmcase/features/support/presentation/pages/support/support_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// پوسته صفحه فهرست تیکت‌های پشتیبانی.
class SupportPage extends StatelessWidget {
  const SupportPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<SupportCubit>()..load(),
      child: const SupportView(),
    );
  }
}
