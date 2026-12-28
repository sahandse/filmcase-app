import 'package:filmcase/core/family/family_mode.dart';
import 'package:filmcase/core/ui/filmcase_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'controller/cubit/release_calendar_cubit.dart';
import 'controller/cubit/release_calendar_state.dart';
import 'widgets/calendar_list.dart';
import 'widgets/calendar_nav_bar.dart';
import 'widgets/calendar_range_label.dart';

/// نمای صفحه تقویم انتشار.
class ReleaseCalendarView extends StatelessWidget {
  const ReleaseCalendarView({super.key});

  @override
  Widget build(BuildContext context) {
    if (FamilyMode.enabled.value) {
      return const Scaffold(body: Center(child: Text('در حالت کودک در دسترس نیست')));
    }
    final cubit = context.read<ReleaseCalendarCubit>();
    return BlocBuilder<ReleaseCalendarCubit, ReleaseCalendarState>(
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('تقویم انتشار'),
            actions: [
              IconButton(
                tooltip: 'بروزرسانی',
                onPressed: state.loading ? null : () => cubit.load(),
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          body: state.loading
              ? const FilmcaseLoading()
              : state.failed
                  ? FilmcaseRetry(
                      onRetry: () => cubit.load(),
                      title: 'دریافت تقویم ناموفق بود',
                    )
                  : Column(children: [
                      CalendarNavBar(
                        todayOnly: state.todayOnly,
                        offset: state.offset,
                        onPrevious: cubit.previousWeek,
                        onThisWeek: cubit.thisWeek,
                        onToday: cubit.today,
                        onNext: cubit.nextWeek,
                      ),
                      CalendarRangeLabel(start: state.start, end: state.end),
                      Padding(
                        padding: const EdgeInsets.all(10),
                        child: Text(
                          'تاریخ‌های انتشار فیلم‌ها و قسمت‌های سریال از IMDb (OMDb) و آرشیو سایت.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                      Expanded(
                        child: CalendarList(rows: state.rows, now: state.now),
                      ),
                    ]),
        );
      },
    );
  }
}
