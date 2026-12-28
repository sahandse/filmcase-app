import 'package:filmcase/core/di/injection_container.dart';
import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'controller/cubit/genre_archive_cubit.dart';
import 'genre_archive_view.dart';

/// پوسته صفحه آرشیو ژانر.
class GenreArchivePage extends StatelessWidget {
  const GenreArchivePage({
    super.key,
    required this.genre,
    this.year = 0,
    this.variant = '',
  });

  final Genre genre;
  final int year;
  final String variant;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<GenreArchiveCubit>()..open(genre),
      child: GenreArchiveView(genre: genre, year: year, variant: variant),
    );
  }
}
