import 'package:filmcase/features/tv/tv_catalog.dart';
import 'package:flutter/material.dart';

/// دکمه‌های جابجایی بین هفته‌ها و امروز در تقویم انتشار.
class CalendarNavBar extends StatelessWidget {
  const CalendarNavBar({
    super.key,
    required this.todayOnly,
    required this.offset,
    required this.onPrevious,
    required this.onThisWeek,
    required this.onToday,
    required this.onNext,
  });

  final bool todayOnly;
  final int offset;
  final VoidCallback onPrevious;
  final VoidCallback onThisWeek;
  final VoidCallback onToday;
  final VoidCallback onNext;

  Widget _action(String label, IconData icon, VoidCallback action,
      {bool selected = false}) {
    final child = Padding(
      padding: const EdgeInsets.all(10),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 18),
        const SizedBox(width: 5),
        Text(label),
      ]),
    );
    return TvDevice.active
        ? TvFocusTile(onPressed: action, selected: selected, child: child)
        : OutlinedButton(onPressed: action, child: child);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        alignment: WrapAlignment.center,
        children: [
          _action('هفته قبل', Icons.chevron_right, onPrevious),
          _action('این هفته', Icons.date_range, onThisWeek,
              selected: !todayOnly && offset == 0),
          _action('امروز', Icons.today, onToday, selected: todayOnly),
          _action('هفته بعد', Icons.chevron_left, onNext),
        ],
      ),
    );
  }
}
