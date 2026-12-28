import 'package:filmcase/features/calendar/release_calendar.dart';
import 'package:flutter/material.dart';

/// نمایش بازه تاریخ‌های انتخاب‌شده در تقویم انتشار.
class CalendarRangeLabel extends StatelessWidget {
  const CalendarRangeLabel({super.key, required this.start, required this.end});

  final DateTime start;
  final DateTime end;

  @override
  Widget build(BuildContext context) {
    return Text(
      '${calendarDateLabel(start)} — ${calendarDateLabel(end)}',
      textAlign: TextAlign.center,
    );
  }
}
