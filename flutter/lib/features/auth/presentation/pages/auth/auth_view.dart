import 'package:filmcase/features/auth/presentation/pages/auth/controller/cubit/auth_cubit.dart';
import 'package:filmcase/features/auth/presentation/pages/auth/controller/cubit/auth_state.dart';
import 'package:filmcase/features/auth/presentation/pages/auth/widgets/auth_mobile_layout.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// نمای صفحه احراز هویت.
class AuthView extends StatelessWidget {
  const AuthView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, state) => AuthMobileLayout(state: state),
    );
  }
}
