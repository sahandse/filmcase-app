import 'package:filmcase/core/di/injection_container.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'browse_view.dart';
import 'controller/cubit/browse_cubit.dart';

class BrowsePage extends StatelessWidget {
  const BrowsePage({super.key, required this.type});

  final String type;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) {
        final cubit = sl<BrowseCubit>();
        cubit.init(type);
        return cubit;
      },
      child: BrowseView(type: type),
    );
  }
}
