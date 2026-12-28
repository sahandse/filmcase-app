import 'package:filmcase/core/ui/filmcase_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'controller/cubit/actors_cubit.dart';
import 'controller/cubit/actors_state.dart';
import 'widgets/actors_grid.dart';
import 'widgets/actors_search_field.dart';

/// نمای صفحه فهرست بازیگران.
class ActorsView extends StatelessWidget {
  const ActorsView({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ActorsCubit>();
    return BlocBuilder<ActorsCubit, ActorsState>(
      builder: (context, state) {
        final visible = state.visible;
        return Scaffold(
          appBar: AppBar(title: const Text('بازیگران')),
          body: Column(children: [
            ActorsSearchField(onChanged: cubit.setQuery),
            Expanded(
              child: state.loading
                  ? const FilmcaseLoading()
                  : state.failed
                      ? FilmcaseRetry(onRetry: cubit.load)
                      : visible.isEmpty
                          ? const FilmcaseEmpty(
                              icon: Icons.person_search_outlined,
                              title: 'بازیگری یافت نشد',
                            )
                          : ActorsGrid(
                              actors: visible,
                              followed: state.followed,
                              onOpen: (actor) => context.push(
                                '/actors/${Uri.encodeComponent(actor.name)}',
                              ),
                              onToggleFollow: cubit.toggleFollow,
                            ),
            ),
          ]),
        );
      },
    );
  }
}
