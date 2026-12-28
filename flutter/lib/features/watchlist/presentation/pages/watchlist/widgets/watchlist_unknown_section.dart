import 'package:filmcase/core/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// فهرست عنوان‌هایی که اطلاعاتشان در دسترس نیست.
class WatchlistUnknownSection extends StatelessWidget {
  const WatchlistUnknownSection({
    super.key,
    required this.keys,
    required this.onRemove,
  });

  final List<String> keys;
  final ValueChanged<String> onRemove;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text(
          'عناوین در دسترس نیست',
          style: TextStyle(color: AppColors.muted, fontSize: 12),
        ),
        const SizedBox(height: 6),
        for (final key in keys)
          ListTile(
            dense: true,
            leading: const Icon(Icons.movie_outlined, color: AppColors.muted),
            title: Text(key, maxLines: 1, overflow: TextOverflow.ellipsis),
            trailing: IconButton(
              tooltip: 'حذف از علاقه‌مندی‌ها',
              icon: const Icon(Icons.close, color: AppColors.muted),
              onPressed: () => onRemove(key),
            ),
          ),
      ]),
    );
  }
}
