import 'package:cached_network_image/cached_network_image.dart';
import 'package:filmcase/features/calendar/domain/entities/calendar_entry.dart';
import 'package:filmcase/features/tv/tv_catalog.dart';
import 'package:flutter/material.dart';

/// کارت یک ردیف تقویم انتشار.
class CalendarEntryTile extends StatelessWidget {
  const CalendarEntryTile({
    super.key,
    required this.entry,
    required this.now,
    required this.onOpen,
  });

  final CalendarEntry entry;
  final DateTime now;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final label = entry.date.isAfter(now)
        ? 'تاریخ اعلام‌شده'
        : entry.available
            ? 'لینک پخش موجود'
            : 'تاریخ انتشار';
    final tile = ListTile(
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: 48,
          height: 64,
          child: CachedNetworkImage(
            imageUrl: entry.still ?? entry.poster ?? '',
            memCacheWidth: 240,
            fit: BoxFit.cover,
            errorWidget: (_, __, ___) => const Icon(Icons.movie_outlined),
          ),
        ),
      ),
      title: Text(entry.title.displayTitle, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        [if (entry.subtitle.isNotEmpty) entry.subtitle, label].join(' • '),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: const Icon(Icons.chevron_left),
      onTap: TvDevice.active ? null : onOpen,
    );
    return Card(
      child: TvDevice.active ? TvFocusTile(onPressed: onOpen, child: tile) : tile,
    );
  }
}
