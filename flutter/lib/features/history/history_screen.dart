import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/di/injection_container.dart';
import 'watch_history.dart';
import '../../core/theme/app_theme.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  bool _unfinished = false;
  final _prefs = sl<SharedPreferences>();
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('تاریخچه تماشا'), actions: [
      IconButton(tooltip: 'پاک کردن تاریخچه', icon: const Icon(Icons.delete_sweep_outlined), onPressed: () async {
        final yes = await showDialog<bool>(context: context, builder: (context) => AlertDialog(title: const Text('تاریخچه پاک شود؟'), actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('انصراف')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('پاک کردن')),
        ]));
        if (yes == true) await WatchHistory.clear(_prefs);
      }),
    ]),
    body: ValueListenableBuilder<int>(valueListenable: WatchHistory.revision, builder: (context, _, __) {
      final entries = WatchHistory.read(_prefs).where((e) => !_unfinished || e['completed'] != true).toList();
      return Column(children: [
        Padding(padding: const EdgeInsets.all(12), child: Wrap(spacing: 8, children: [
          ChoiceChip(label: const Text('همه'), selected: !_unfinished, onSelected: (_) => setState(() => _unfinished = false)),
          ChoiceChip(label: const Text('نیمه‌تمام'), selected: _unfinished, onSelected: (_) => setState(() => _unfinished = true)),
        ])),
        Expanded(child: entries.isEmpty ? const Center(child:Column(mainAxisSize:MainAxisSize.min,children:[Icon(Icons.history,size:64,color:AppColors.muted),SizedBox(height:12),Text('تاریخچه‌ای موجود نیست')])) : ListView.builder(padding:const EdgeInsets.all(16),itemCount: entries.length, itemBuilder: (context, i) {
          final e = entries[i];
          final poster = e['poster']?.toString() ?? '';
          return Padding(padding:const EdgeInsets.only(bottom:10),child:Card(child:ListTile(contentPadding:const EdgeInsets.all(12),
            leading: poster.isEmpty ? const Icon(Icons.history) : CachedNetworkImage(imageUrl: poster, memCacheWidth: 240, maxWidthDiskCache: 360, width: 54, height: 80, fit: BoxFit.cover, errorWidget: (_, __, ___) => const Icon(Icons.movie)),
            title: Text(e['title']?.toString() ?? '',maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontWeight:FontWeight.bold)),
            subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(e['completed'] == true ? 'تماشا شده' : '${(WatchHistory.progress(e)*100).round()}٪'),
              const SizedBox(height:6),
              LinearProgressIndicator(value: WatchHistory.progress(e),minHeight:5,borderRadius:BorderRadius.circular(8)),
            ]),
            onTap: () { final slug = e['slug']?.toString() ?? ''; if (slug.isNotEmpty) context.push('/detail/${Uri.encodeComponent(slug)}'); },
            trailing: IconButton(tooltip: 'حذف از تاریخچه', icon: const Icon(Icons.close), onPressed: () => WatchHistory.remove(_prefs, e['key'].toString())),
          )));
        })),
      ]);
    }),
  );
}
