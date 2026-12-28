import 'package:filmcase/core/di/injection_container.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'controller/cubit/release_calendar_cubit.dart';
import 'release_calendar_view.dart';

/// پوسته صفحه تقویم انتشار.
class ReleaseCalendarPage extends StatelessWidget {
  const ReleaseCalendarPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<ReleaseCalendarCubit>()..load(),
      child: const ReleaseCalendarView(),
    );
  }
}
