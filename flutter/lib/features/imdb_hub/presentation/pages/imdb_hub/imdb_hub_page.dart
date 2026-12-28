import 'package:filmcase/core/di/injection_container.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'controller/cubit/imdb_hub_cubit.dart';
import 'imdb_hub_view.dart';

class ImdbHubPage extends StatelessWidget {
  const ImdbHubPage({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) {
        final cubit = sl<ImdbHubCubit>();
        cubit.initTab(initialTab);
        cubit.load();
        return cubit;
      },
      child: const ImdbHubView(),
    );
  }
}
