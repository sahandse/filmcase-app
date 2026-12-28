import 'package:filmcase/core/di/injection_container.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'controller/cubit/history_cubit.dart';
import 'history_view.dart';

/// پوسته صفحه تاریخچه تماشا.
class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<HistoryCubit>()..load(),
      child: const HistoryView(),
    );
  }
}
