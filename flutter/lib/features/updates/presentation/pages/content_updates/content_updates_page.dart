import 'package:filmcase/core/di/injection_container.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'content_updates_view.dart';
import 'controller/cubit/content_updates_cubit.dart';

/// پوسته صفحه مرکز بروزرسانی.
class ContentUpdatesPage extends StatelessWidget {
  const ContentUpdatesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<ContentUpdatesCubit>()..load(),
      child: const ContentUpdatesView(),
    );
  }
}
