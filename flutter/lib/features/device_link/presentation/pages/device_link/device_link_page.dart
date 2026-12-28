import 'package:filmcase/core/di/injection_container.dart';
import 'package:filmcase/features/device_link/domain/usecases/extract_device_code_usecase.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'controller/cubit/device_link_cubit.dart';
import 'device_link_view.dart';

/// پوسته صفحه ورود آسان.
class DeviceLinkPage extends StatelessWidget {
  const DeviceLinkPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<DeviceLinkCubit>()..checkLogin(),
      child: DeviceLinkView(extract: sl<ExtractDeviceCodeUseCase>()),
    );
  }
}
