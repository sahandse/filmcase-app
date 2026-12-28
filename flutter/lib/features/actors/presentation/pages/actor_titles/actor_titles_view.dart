import 'package:filmcase/core/ui/filmcase_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'controller/cubit/actor_titles_cubit.dart';
import 'controller/cubit/actor_titles_state.dart';
import 'widgets/actor_titles_grid.dart';

/// نمای صفحه عنوان‌های یک بازیگر.
class ActorTitlesView extends StatelessWidget {
  const ActorTitlesView({super.key, required this.actorName});

  final String actorName;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ActorTitlesCubit>();
    return BlocBuilder<ActorTitlesCubit, ActorTitlesState>(
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(title: Text(actorName)),
          body: state.loading
              ? const FilmcaseLoading()
              : state.failed
                  ? FilmcaseRetry(onRetry: cubit.load)
                  : state.titles.isEmpty
                      ? const FilmcaseEmpty(
                          icon: Icons.movie_outlined,
                          title: 'عنوانی یافت نشد',
                        )
                      : ActorTitlesGrid(titles: state.titles),
        );
      },
    );
  }
}
