import 'package:filmcase/core/family/family_mode.dart';
import 'package:filmcase/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'controller/cubit/personal_library_cubit.dart';
import 'controller/cubit/personal_library_state.dart';
import 'widgets/library_list.dart';
import 'widgets/library_tabs.dart';

/// نمای صفحه کتابخانه شخصی.
class PersonalLibraryView extends StatelessWidget {
  const PersonalLibraryView({super.key});

  @override
  Widget build(BuildContext context) {
    if (FamilyMode.enabled.value) {
      return const Scaffold(body: Center(child: Text('در حالت کودک در دسترس نیست')));
    }
    final cubit = context.read<PersonalLibraryCubit>();
    return BlocBuilder<PersonalLibraryCubit, PersonalLibraryState>(
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(title: const Text('کتابخانه شخصی')),
          body: Column(children: [
            LibraryTabs(
              savedCount: state.savedCount,
              activeCount: state.active.length,
              finishedCount: state.finished.length,
              tab: state.tab,
              onOpenWatchlist: () async {
                await context.push('/watchlist');
                if (context.mounted) await cubit.load();
              },
              onSelectActive: cubit.selectActive,
              onSelectFinished: cubit.selectFinished,
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  'فقط روی همین دستگاه',
                  style: TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ),
            ),
            Expanded(child: LibraryList(rows: state.rows)),
          ]),
        );
      },
    );
  }
}
