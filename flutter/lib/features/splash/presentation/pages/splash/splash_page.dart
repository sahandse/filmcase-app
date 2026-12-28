import 'package:filmcase/core/di/injection_container.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'controller/cubit/splash_cubit.dart';
import 'splash_view.dart';

/// پوسته صفحه شروع برنامه.
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<SplashCubit>()..bootstrap(),
      child: const SplashView(),
    );
  }
}
