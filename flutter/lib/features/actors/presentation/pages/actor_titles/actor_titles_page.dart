import 'package:filmcase/core/di/injection_container.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'actor_titles_view.dart';
import 'controller/cubit/actor_titles_cubit.dart';

/// پوسته صفحه عنوان‌های یک بازیگر.
class ActorTitlesPage extends StatelessWidget {
  const ActorTitlesPage({super.key, required this.actorName});

  final String actorName;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<ActorTitlesCubit>()..open(actorName),
      child: ActorTitlesView(actorName: actorName),
    );
  }
}
