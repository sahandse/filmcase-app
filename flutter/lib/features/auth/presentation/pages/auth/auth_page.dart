import 'package:filmcase/core/di/injection_container.dart';
import 'package:filmcase/features/auth/presentation/pages/auth/auth_view.dart';
import 'package:filmcase/features/auth/presentation/pages/auth/controller/cubit/auth_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// پوسته صفحه احراز هویت.
class AuthPage extends StatelessWidget {
  const AuthPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<AuthCubit>(),
      child: const AuthView(),
    );
  }
}
