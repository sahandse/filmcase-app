import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:filmcase/core/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// منوی پایین صفحه برای حذف یا دیدن جزئیات یک عنوان.
class WatchlistFavoriteSheet extends StatelessWidget {
  const WatchlistFavoriteSheet({super.key, required this.title});

  final MediaTitle title;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(
          title: Text(
            title.displayTitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
        ListTile(
          leading: const Icon(Icons.favorite_border, color: AppColors.primary),
          title: const Text('حذف از علاقه‌مندی‌ها'),
          onTap: () => Navigator.pop(context, true),
        ),
        ListTile(
          leading: const Icon(Icons.info_outline),
          title: const Text('جزئیات عنوان'),
          onTap: () => Navigator.pop(context, false),
        ),
      ]),
    );
  }
}
