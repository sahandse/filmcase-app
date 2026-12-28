import 'package:filmcase/core/di/injection_container.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'controller/cubit/family_cubit.dart';
import 'family_view.dart';

/// پوسته صفحه کنترل والدین.
class FamilyPage extends StatelessWidget {
  const FamilyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<FamilyCubit>()..init(),
      child: const FamilyView(),
    );
  }
}
