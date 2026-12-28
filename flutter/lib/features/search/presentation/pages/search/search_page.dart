import 'package:filmcase/core/di/injection_container.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'controller/cubit/search_cubit.dart';
import 'search_view.dart';

class SearchPage extends StatelessWidget {
  const SearchPage({super.key, this.initialQuery});

  final String? initialQuery;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) {
        final cubit = sl<SearchCubit>();
        cubit.init();
        final initial = initialQuery?.trim() ?? '';
        if (initial.length >= 2) {
          // handled in view after first frame
        }
        return cubit;
      },
      child: SearchView(initialQuery: initialQuery),
    );
  }
}
