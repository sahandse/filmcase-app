import 'package:filmcase/core/di/injection_container.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:filmcase/features/detail/detail_view.dart';
import 'controller/cubit/detail_cubit.dart';

class DetailPage extends StatelessWidget {
  const DetailPage({super.key, this.slug, this.resumeKey, this.openPlayback = false});

  final String? slug;
  final String? resumeKey;
  final bool openPlayback;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) {
        final cubit = sl<DetailCubit>();
        if (slug != null && slug!.isNotEmpty) {
          cubit.load(slug!);
        }
        return cubit;
      },
      child: DetailView(slug: slug, resumeKey: resumeKey, openPlayback: openPlayback),
    );
  }
}
