import 'package:filmcase/core/di/injection_container.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../tv_catalog.dart';
import 'controller/cubit/tv_catalog_cubit.dart';

class TvCatalogPage extends StatelessWidget {
  const TvCatalogPage({super.key, this.type = '', this.search = false, this.initialQuery = ''});

  final String type;
  final bool search;
  final String initialQuery;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) {
        final cubit = sl<TvCatalogCubit>();
        cubit.init(type: type, search: search, initialQuery: initialQuery);
        return cubit;
      },
      child: TvCatalog(type: type, search: search, initialQuery: initialQuery),
    );
  }
}
