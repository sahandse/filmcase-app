import 'package:filmcase/core/family/family_mode.dart';
import 'package:filmcase/core/ui/filmcase_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'controller/cubit/content_updates_cubit.dart';
import 'controller/cubit/content_updates_state.dart';
import 'widgets/content_updates_filter_bar.dart';
import 'widgets/content_updates_list.dart';

/// نمای صفحه مرکز بروزرسانی.
class ContentUpdatesView extends StatelessWidget {
  const ContentUpdatesView({super.key});

  @override
  Widget build(BuildContext context) {
    if (FamilyMode.enabled.value) {
      return const Scaffold(body: Center(child: Text('در حالت کودک در دسترس نیست')));
    }
    return BlocBuilder<ContentUpdatesCubit, ContentUpdatesState>(
      builder: (context, state) {
        final cubit = context.read<ContentUpdatesCubit>();
        final rows = state.rows
            .where((t) => FamilyMode.allows(t) && (state.type.isEmpty || t.type == state.type))
            .toList();
        return Scaffold(
          appBar: AppBar(
            title: const Text('مرکز بروزرسانی'),
            actions: [
              IconButton(
                tooltip: 'بروزرسانی',
                onPressed: state.loading ? null : cubit.load,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          body: state.loading
              ? const FilmcaseLoading()
              : state.failed
                  ? FilmcaseRetry(onRetry: cubit.load)
                  : Column(children: [
                      ContentUpdatesFilterBar(
                        selectedType: state.type,
                        onTypeSelected: cubit.selectType,
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          'آخرین تاریخ تغییر عناوین دریافت‌شده از خانه؛ نوع تغییر فقط در صورت اعلام سرور مشخص است.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                      Expanded(child: ContentUpdatesList(rows: rows)),
                    ]),
        );
      },
    );
  }
}
