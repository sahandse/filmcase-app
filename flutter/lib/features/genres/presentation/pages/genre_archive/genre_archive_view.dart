import 'package:filmcase/core/family/family_mode.dart';
import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:filmcase/core/ui/filmcase_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'controller/cubit/genre_archive_cubit.dart';
import 'controller/cubit/genre_archive_state.dart';
import 'widgets/genre_archive_grid.dart';
import 'widgets/genre_archive_type_filter.dart';

/// نمای صفحه آرشیو ژانر.
class GenreArchiveView extends StatelessWidget {
  const GenreArchiveView({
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
    return BlocBuilder<GenreArchiveCubit, GenreArchiveState>(
      builder: (context, state) {
        final cubit = context.read<GenreArchiveCubit>();
        final rows = catalogueUpdatedFirst(
          state.items.values.where(
            (t) =>
                FamilyMode.allows(t) &&
                (year == 0 || t.year == year) &&
                (variant.isEmpty || t.hasVariant(variant)),
          ),
        );
        return Scaffold(
          appBar: AppBar(
            title: Text(genre.name),
            actions: [
              IconButton(
                onPressed: () => cubit.load(),
                icon: const Icon(Icons.refresh),
                tooltip: 'بروزرسانی',
              ),
            ],
          ),
          body: Column(children: [
            GenreArchiveTypeFilter(type: state.type, onTypeSelected: cubit.selectType),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                !FamilyMode.enabled.value && year == 0 && variant.isEmpty && state.total != null
                    ? '${rows.length} از ${state.total} عنوان'
                    : '${rows.length} عنوان بارگذاری‌شده',
              ),
            ),
            if (state.loading) const LinearProgressIndicator(),
            Expanded(
              child: rows.isEmpty && !state.loading && state.next == null
                  ? FilmcaseEmpty(
                      icon: Icons.movie_outlined,
                      title: state.failed ? 'دریافت ناموفق بود' : 'عنوانی در دسترس نیست',
                      actionLabel: state.failed ? 'تلاش مجدد' : null,
                      onAction: state.failed ? () => cubit.load() : null,
                    )
                  : GenreArchiveGrid(rows: rows),
            ),
            if (state.next != null && !state.loading)
              TextButton(
                onPressed: () => cubit.load(append: true),
                child: Text(state.failed ? 'تلاش مجدد' : 'نمایش عناوین بیشتر'),
              ),
          ]),
        );
      },
    );
  }
}
