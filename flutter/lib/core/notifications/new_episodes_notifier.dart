import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import '../api/api_constants.dart';

const String _prefKeyToggle = 'filmcase_new_episodes_notifications';
const String _keySeenIds = 'seen_episode_ids';
const String _channelId = 'new_episodes';
const String _workName = 'filmcase_new_episodes_check';

@pragma('vm:entry-point')
void newEpisodesCallbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      if ((prefs.getBool('filmcase_family_mode') ?? false) || !(prefs.getBool(_prefKeyToggle) ?? true)) {
        return true;
      }

      final dio = Dio(BaseOptions(
        connectTimeout: const Duration(seconds: ApiConstants.connectTimeoutSeconds),
        receiveTimeout: const Duration(seconds: ApiConstants.readTimeoutSeconds),
      ));
      final response = await dio.get<String>(
        '${ApiConstants.baseApiUrl}${ApiConstants.endpointHome}',
        options: Options(responseType: ResponseType.plain, headers: const {'Accept': 'application/json'}),
      );
      final body = response.data ?? '';
      if (body.isEmpty) return true;

      final decoded = jsonDecode(body);
      final map = decoded is Map ? Map<String, dynamic>.from(decoded) : <String, dynamic>{};
      final data = map['data'] is Map ? Map<String, dynamic>.from(map['data']) : map;
      final episodes = data['latest_episodes'] ?? data['episodes'];
      if (episodes is! List) return true;

      final seenRaw = prefs.getString(_keySeenIds);
      final seen = (seenRaw == null || seenRaw.isEmpty)
          ? <String>{}
          : seenRaw.split(',').where((s) => s.trim().isNotEmpty).toSet();

      final ids = <String>[];
      final fresh = <String>[];
      for (final e in episodes) {
        if (e is! Map) continue;
        final ep = Map<String, dynamic>.from(e);
        final id = (ep['id'] ?? '').toString();
        if (id.isEmpty) continue;
        ids.add(id);
        if (seen.isEmpty || seen.contains(id)) continue;
        final parent = ep['title'] is Map ? Map<String, dynamic>.from(ep['title']) : <String, dynamic>{};
        final parts = <String>[
          (parent['name'] ?? '').toString(),
          (ep['label'] ?? '').toString(),
          (ep['name'] ?? '').toString(),
        ].where((s) => s.trim().isNotEmpty).toList();
        if (parts.isNotEmpty) fresh.add(parts.join(' • '));
      }

      await prefs.setString(_keySeenIds, {...ids, ...seen}.take(300).join(','));

      if (fresh.isEmpty) return true;

      await prefs.reload();
      if ((prefs.getBool('filmcase_family_mode') ?? false) || !(prefs.getBool(_prefKeyToggle) ?? true)) return true;
      await _showNotification(fresh);
    } catch (_) {
      // retry not critical
    }
    return true;
  });
}

Future<void> _showNotification(List<String> fresh) async {
  final plugin = FlutterLocalNotificationsPlugin();
  const androidInit = AndroidInitializationSettings('@android:drawable/ic_dialog_info');
  await plugin.initialize(const InitializationSettings(android: androidInit));

  final androidPlugin = plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
  if (androidPlugin != null) {
    const channel = AndroidNotificationChannel(
      _channelId,
      'قسمت‌های تازه',
      description: 'اطلاع از انتشار قسمت‌های جدید سریال‌ها',
      importance: Importance.defaultImportance,
    );
    await androidPlugin.createNotificationChannel(channel);
  }

  final lines = fresh.take(4).toList();
  final title = fresh.length == 1 ? 'قسمت جدید منتشر شد' : '${fresh.length} قسمت جدید منتشر شد';

  await plugin.show(
    4101,
    title,
    lines.isNotEmpty ? lines.first : title,
    NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        'قسمت‌های تازه',
        channelDescription: 'اطلاع از انتشار قسمت‌های جدید سریال‌ها',
        styleInformation: BigTextStyleInformation(lines.join('\n')),
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
    ),
  );
}

class NewEpisodesNotifier {
  static Future<void> familyModeChanged(bool enabled) async {
    if(enabled) {
      try { await Workmanager().cancelByUniqueName(_workName); } catch (_) {}
      try { final plugin=FlutterLocalNotificationsPlugin(); await plugin.cancel(4101); } catch (_) {}
    } else if(await isEnabled()) { await schedule(); }
  }
  static Future<void> setEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefKeyToggle, enabled);
    if (enabled) {
      await schedule();
    } else {
      try {
        await Workmanager().cancelByUniqueName(_workName);
      } catch (_) {}
    }
  }

  static Future<bool> isEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_prefKeyToggle) ?? true;
  }

  static Future<void> schedule() async {
    try {
      final prefs=await SharedPreferences.getInstance();
      await prefs.reload();
      if(prefs.getBool('filmcase_family_mode')??false)return;
      await Workmanager().registerPeriodicTask(
        _workName,
        _workName,
        frequency: const Duration(hours: 12),
        constraints: Constraints(networkType: NetworkType.connected),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
      );
    } catch (_) {}
  }

  static Future<void> init() async {
    try {
      await Workmanager().initialize(newEpisodesCallbackDispatcher, isInDebugMode: false);
    } catch (_) {}
    final enabled = await isEnabled();
    if (enabled) {
      await schedule();
    }
  }
}