import 'package:filmcase/core/di/injection_container.dart';
import 'package:filmcase/features/support/presentation/pages/title_request/controller/cubit/title_request_cubit.dart';
import 'package:filmcase/features/support/presentation/pages/title_request/title_request_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// پوسته صفحه درخواست فیلم و سریال.
class TitleRequestPage extends StatelessWidget {
  const TitleRequestPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<TitleRequestCubit>(),
      child: const TitleRequestView(),
    );
  }
}
