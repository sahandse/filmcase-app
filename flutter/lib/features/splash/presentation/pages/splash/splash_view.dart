import 'package:filmcase/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'controller/cubit/splash_cubit.dart';
import 'controller/cubit/splash_state.dart';
import 'widgets/splash_logo_section.dart';
import 'widgets/splash_status_section.dart';

/// نمای صفحه شروع برنامه.
class SplashView extends StatelessWidget {
  const SplashView({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SplashCubit>();
    return BlocConsumer<SplashCubit, SplashState>(
      listener: (context, state) {
        if (state.ready) context.go('/home');
      },
      builder: (context, state) {
        return Scaffold(
          body: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF15100A), AppColors.background, AppColors.background],
                stops: [0, .45, 1],
              ),
            ),
            child: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SplashLogoSection(),
                    SplashStatusSection(
                      error: state.error,
                      updateRequired: state.updateRequired,
                      updateUrl: state.updateUrl,
                      onRetry: cubit.bootstrap,
                    ),
                  ],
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
