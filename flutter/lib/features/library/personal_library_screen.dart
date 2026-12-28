import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/di/injection_container.dart';
import '../../core/family/family_mode.dart';
import '../../core/theme/app_theme.dart';
import '../history/watch_history.dart';
import '../tv/tv_catalog.dart';

class PersonalLibraryScreen extends StatefulWidget {
  const PersonalLibraryScreen({super.key});
  @override
  State<PersonalLibraryScreen> createState() => _PersonalLibraryScreenState();
}

class _PersonalLibraryScreenState extends State<PersonalLibraryScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    if (FamilyMode.enabled.value) {
      return const Scaffold(body: Center(child: Text('در حالت کودک در دسترس نیست')));
    }
    final prefs = sl<SharedPreferences>();
    return Scaffold(
      appBar: AppBar(title: const Text('کتابخانه شخصی')),
      body: ValueListenableBuilder<int>(
        valueListenable: WatchHistory.revision,
        builder: (context, _, __) {
          final history = WatchHistory.read(prefs);
          final active = history.where((e) => e['completed'] != true).toList();
          final finished = history.where((e) => e['completed'] == true).toList();
          final rows = _tab == 1 ? active : finished;
          final saved = (prefs.getStringList('filmcase_saved_titles') ?? []).length;
          return Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Wrap(spacing: 8, runSpacing: 8, children: [
                OutlinedButton.icon(
                  onPressed: () async {
                    await context.push('/watchlist');
                    if (mounted) setState(() {});
                  },
                  icon: const Icon(Icons.bookmark_border),
                  label: Text('می‌خواهم ببینم ($saved)'),
                ),
                ChoiceChip(label: Text('در حال تماشا (${active.length})'), selected: _tab == 1, onSelected: (_) => setState(() => _tab = 1)),
                ChoiceChip(label: Text('تماشا شده (${finished.length})'), selected: _tab != 1, onSelected: (_) => setState(() => _tab = 2)),
              ]),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text('فقط روی همین دستگاه', style: TextStyle(color: AppColors.muted, fontSize: 12)),
              ),
            ),
            Expanded(
              child: rows.isEmpty
                  ? const Center(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.play_circle_outline, size: 52, color: AppColors.muted),
                        SizedBox(height: 10),
                        Text('هنوز موردی ثبت نشده', style: TextStyle(color: AppColors.muted)),
                      ]),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      itemCount: rows.length,
                      separatorBuilder: (_, __) => const Divider(height: 1, indent: 16, endIndent: 16),
                      itemBuilder: (context, index) {
                        final row = rows[index];
                        final slug = row['slug']?.toString() ?? '';
                        void open() {
                          if (slug.isNotEmpty && !FamilyMode.enabled.value) {
                            context.push('/detail/' + Uri.encodeComponent(slug));
                          }
                        }

                        final done = row['completed'] == true;
                        final tile = ListTile(
                          leading: Icon(done ? Icons.check_circle_outline : Icons.play_circle_outline, color: done ? AppColors.muted : AppColors.primary),
                          title: Text(row['title']?.toString() ?? ''),
                          subtitle: LinearProgressIndicator(value: WatchHistory.progress(row)),
                          onTap: TvDevice.active ? null : open,
                        );
                        return TvDevice.active ? TvFocusTile(onPressed: open, child: tile) : tile;
                      },
                    ),
            ),
          ]);
        },
      ),
    );
  }
}
