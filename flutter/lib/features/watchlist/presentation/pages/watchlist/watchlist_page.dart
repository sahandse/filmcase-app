import 'package:filmcase/core/di/injection_container.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'controller/cubit/watchlist_cubit.dart';
import 'watchlist_view.dart';

/// پوسته صفحه لیست علاقه‌مندی؛ Cubit را فراهم می‌کند.
class WatchlistPage extends StatelessWidget {
  const WatchlistPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<WatchlistCubit>()..load(),
      child: const WatchlistView(),
    );
  }
}
