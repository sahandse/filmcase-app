import 'package:filmcase/core/di/injection_container.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'actors_view.dart';
import 'controller/cubit/actors_cubit.dart';

/// پوسته صفحه فهرست بازیگران.
class ActorsPage extends StatelessWidget {
  const ActorsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<ActorsCubit>()..load(),
      child: const ActorsView(),
    );
  }
}
