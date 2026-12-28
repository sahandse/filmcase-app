import 'package:filmcase/core/family/family_mode.dart';
import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:filmcase/core/ui/filmcase_ui.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'content_updates_tile.dart';

/// فهرست عناوین بروزرسانی‌شده یا پیام خالی بودن.
class ContentUpdatesList extends StatelessWidget {
  const ContentUpdatesList({super.key, required this.rows});

  final List<MediaTitle> rows;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) {
      return const FilmcaseEmpty(icon: Icons.update, title: 'بروزرسانی ثبت نشده');
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: rows.length,
      itemBuilder: (context, index) {
        final title = rows[index];
        void open() {
          if (FamilyMode.allows(title) && title.slug != null) {
            context.push('/detail/${Uri.encodeComponent(title.slug!)}');
          }
        }

        return ContentUpdatesTile(title: title, onOpen: open);
      },
    );
  }
}
