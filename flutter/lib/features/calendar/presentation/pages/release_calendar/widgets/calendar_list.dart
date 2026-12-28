import 'package:filmcase/core/family/family_mode.dart';
import 'package:filmcase/core/ui/filmcase_ui.dart';
import 'package:filmcase/features/calendar/domain/entities/calendar_entry.dart';
import 'package:filmcase/features/calendar/release_calendar.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'calendar_entry_tile.dart';

/// فهرست ردیف‌های تقویم انتشار با سرگروه روزها.
class CalendarList extends StatelessWidget {
  const CalendarList({super.key, required this.rows, required this.now});

  final List<CalendarEntry> rows;
  final DateTime now;

  static const _days = ['دوشنبه', 'سه‌شنبه', 'چهارشنبه', 'پنجشنبه', 'جمعه', 'شنبه', 'یکشنبه'];

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) {
      return const FilmcaseEmpty(
        icon: Icons.calendar_month,
        title: 'تاریخ انتشاری ثبت نشده',
        detail: 'برای این بازه تاریخ انتشار در آرشیو وجود ندارد.',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: rows.length,
      itemBuilder: (context, index) {
        final row = rows[index];
        void open() {
          if (FamilyMode.allows(row.title)) {
            context.push('/detail/${Uri.encodeComponent(row.title.slug!)}');
          }
        }

        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (index == 0 || rows[index - 1].date != row.date)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                '${_days[row.date.weekday - 1]} • ${calendarDateLabel(row.date)}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
          CalendarEntryTile(entry: row, now: now, onOpen: open),
        ]);
      },
    );
  }
}
