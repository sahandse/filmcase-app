import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/models/download_models.dart';

class DownloadRepository {
  DownloadRepository(this._prefs);

  final SharedPreferences _prefs;
  final Dio _dio = Dio();
  final Map<String, CancelToken> _jobs = {};
  final List<DownloadEntry> _entries = [];
  final StreamController<List<DownloadEntry>> _controller =
      StreamController<List<DownloadEntry>>.broadcast();
  bool _loaded = false;
  int _idSeq = 0;
  static const int _maxConcurrent = 2;

  void _pumpQueue() {
    if (_jobs.length >= _maxConcurrent) return;
    for (final entry in List<DownloadEntry>.from(_entries.reversed)) {
      if (_jobs.length >= _maxConcurrent) break;
      if (entry.status == DownloadStatus.pending && !_jobs.containsKey(entry.id)) {
        unawaited(startDownload(entry.id));
      }
    }
  }

  static const String _prefsKey = 'filmcase_downloads';

  Stream<List<DownloadEntry>> get downloads => _controller.stream;
  List<DownloadEntry> get current => List.unmodifiable(_entries);

  Future<void> loadPersistedAndSync() async {
    if (!_loaded) {
      _loaded = true;
      final raw = _prefs.getString(_prefsKey);
      if (raw != null && raw.isNotEmpty) {
        try {
          final arr = jsonDecode(raw) as List<dynamic>;
          _entries
            ..clear()
            ..addAll(arr
                .whereType<Map>()
                .map((e) => DownloadEntry.fromJson(Map<String, dynamic>.from(e))));
        } catch (_) {}
      }
      await syncStatuses();
      for (var i = 0; i < _entries.length; i++) {
        if (_entries[i].status == DownloadStatus.running) {
          _entries[i] = _entries[i].copyWith(status: DownloadStatus.pending);
        }
      }
      await _persist();
      _pumpQueue();
    } else {
      await syncStatuses();
    }
    _emit();
  }

  Future<DownloadEntry?> enqueueDownload({
    required String title,
    String? subtitle,
    String? posterUrl,
    required String qualityLabel,
    String? audioTag,
    required String sourceUrl,
    String? subtitleUrl,
    bool wifiOnly = false,
  }) async {
    await loadPersistedAndSync();
    final uri = Uri.tryParse(sourceUrl);
    if (uri == null || !['http', 'https'].contains(uri.scheme) || isHlsStreamUrl(sourceUrl)) {
      return null;
    }
    try {
      for (final existing in _entries) {
        if (existing.sourceUrl == sourceUrl && existing.title == title) {
          if (existing.status == DownloadStatus.failed || existing.status == DownloadStatus.paused) resumeDownload(existing);
          return existing;
        }
      }
      final dir = await _downloadDirectory();
      final ext = _inferExtension(sourceUrl);
      final baseName = _sanitizeFileName('${title}_$qualityLabel');
      final fileName = '${baseName}_${DateTime.now().millisecondsSinceEpoch % 100000}.$ext';
      final targetFile = File('${dir.path}/$fileName');

      final entry = DownloadEntry(
        id: _uuid(),
        title: title,
        subtitle: subtitle,
        posterUrl: posterUrl,
        qualityLabel: qualityLabel,
        audioTag: audioTag,
        sourceUrl: sourceUrl,
        localFilePath: targetFile.path,
        status: DownloadStatus.pending,
        createdAtMs: DateTime.now().millisecondsSinceEpoch,
        subtitleUrl: subtitleUrl,
        wifiOnly: wifiOnly,
      );
      _entries.insert(0, entry);
      await _persist();
      _emit();
      _pumpQueue();
      return entry;
    } catch (_) {
      return null;
    }
  }

  void pauseDownload(DownloadEntry entry) {
    if (entry.status == DownloadStatus.completed) return;
    final token = _jobs[entry.id];
    token?.cancel('paused');
    _updateEntry(entry.id, persist: true, transform: (e) => e.copyWith(status: DownloadStatus.paused));
    _pumpQueue();
  }

  void resumeDownload(DownloadEntry entry) {
    if (entry.status == DownloadStatus.completed) return;
    _updateEntry(entry.id, persist: true, transform: (e) => e.copyWith(status: DownloadStatus.pending));
    _pumpQueue();
  }

  Future<void> syncStatuses() async {
    var changed = false;
    final synced = _entries.map((entry) {
      final file = File(entry.localFilePath);
      if (entry.status == DownloadStatus.completed && (!file.existsSync() || file.lengthSync() == 0)) {
        changed = true;
        return entry.copyWith(status: DownloadStatus.failed, downloadedBytes: 0, totalBytes: 0);
      }
      if (entry.status == DownloadStatus.completed && file.existsSync() && file.lengthSync() > 0) {
        if (entry.downloadedBytes != file.lengthSync() || entry.totalBytes != file.lengthSync()) {
          changed = true;
        }
        return entry.copyWith(downloadedBytes: file.lengthSync(), totalBytes: file.lengthSync());
      }
      return entry;
    }).toList();
    if (changed) {
      _entries
        ..clear()
        ..addAll(synced);
      await _persist();
      _emit();
    }
  }

  Future<void> deleteDownload(DownloadEntry entry) async {
    final token = _jobs[entry.id];
    token?.cancel('deleted');
    _entries.removeWhere((e) => e.id == entry.id);
    while (_jobs.containsKey(entry.id)) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    try {
      final f = File(entry.localFilePath);
      if (await f.exists()) await f.delete();
      for (final ext in ['srt', 'vtt']) {
        final sidecar = _sidecarFile(entry, ext);
        if (await sidecar.exists()) await sidecar.delete();
      }
    } catch (_) {}
    _entries.removeWhere((e) => e.id == entry.id);
    await _persist();
    _emit();
  }

  Future<DownloadEntry?> retryDownload(DownloadEntry entry) async {
    resumeDownload(entry);
    return entry;
  }

  File _sidecarFile(DownloadEntry entry, String ext) {
    final path = entry.localFilePath;
    final dot = path.lastIndexOf('.');
    return File('${dot > 0 ? path.substring(0, dot) : path}.$ext');
  }

  String? offlineSubtitlePath(DownloadEntry entry) {
    for (final ext in ['srt', 'vtt']) {
      final file = _sidecarFile(entry, ext);
      if (file.existsSync() && file.lengthSync() > 0) return file.path;
    }
    return null;
  }

  String? buildOfflinePlaybackPath(DownloadEntry entry) {
    final file = File(entry.localFilePath);
    if (entry.status == DownloadStatus.completed && file.existsSync() && file.lengthSync() > 0) {
      return file.path;
    }
    return null;
  }

  Future<void> startDownload(String entryId) async {
    if (_jobs.containsKey(entryId) || _jobs.length >= _maxConcurrent) return;
    final token = CancelToken();
    _jobs[entryId] = token;
    try {
      final entry = _entries.firstWhere((e) => e.id == entryId);
      if (entry.status != DownloadStatus.pending && entry.status != DownloadStatus.running) {
        _jobs.remove(entryId);
        return;
      }
      if (entry.wifiOnly && await _isMeteredNetwork()) {
        _updateEntry(entryId, persist: true, transform: (e) => e.copyWith(status: DownloadStatus.paused));
        _jobs.remove(entryId);
        return;
      }

      if (token.isCancelled) return;
      _updateEntry(entryId, persist: true, transform: (e) => e.copyWith(status: DownloadStatus.running));
      final target = File(entry.localFilePath);
      var startByte = target.existsSync() ? target.lengthSync() : 0;
      _updateEntry(entryId, transform: (e) => e.copyWith(downloadedBytes: startByte));

      var lastPersist = DateTime.now().millisecondsSinceEpoch;
      await _downloadFile(entry.sourceUrl, target, startByte, token, (done, total) {
        if (token.isCancelled) return;
        _updateEntry(entryId, transform: (e) => e.copyWith(
              downloadedBytes: done,
              totalBytes: total > 0 ? total : e.totalBytes,
            ));
        final now = DateTime.now().millisecondsSinceEpoch;
        if (now - lastPersist > 1500) {
          lastPersist = now;
          unawaited(_persist());
        }
      });

      if (token.isCancelled) return;
      final size = await target.length();
      _updateEntry(entryId, persist: true, transform: (e) => e.copyWith(
            status: DownloadStatus.completed,
            downloadedBytes: size,
            totalBytes: size,
          ));
      await _downloadSubtitleSidecar(entry, token);
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) {
        // paused/cancelled; status already set by caller
      } else {
        _updateEntry(entryId, persist: true, transform: (e) => e.copyWith(status: DownloadStatus.failed));
      }
    } catch (_) {
      if (!token.isCancelled) _updateEntry(entryId, persist: true, transform: (e) => e.copyWith(status: DownloadStatus.failed));
    } finally {
      if (identical(_jobs[entryId], token)) _jobs.remove(entryId);
      _pumpQueue();
    }
  }

  Future<void> _downloadFile(
    String url,
    File target,
    int startByte,
    CancelToken token,
    void Function(int done, int total) onProgress,
  ) async {
    final headers = <String, dynamic>{};
    if (startByte > 0) headers['Range'] = 'bytes=$startByte-';

    final response = await _dio.get<ResponseBody>(
      url,
      cancelToken: token,
      options: Options(
        responseType: ResponseType.stream,
        headers: headers,
        validateStatus: (s) => s != null && (s >= 200 && s < 300 || s == 206),
      ),
    );

    final status = response.statusCode ?? 0;
    final partial = status == 206;
    final append = partial && startByte > 0 && await target.exists();
    if (partial) {
      final range = response.headers.value('content-range') ?? '';
      final match = RegExp(r'^bytes (\d+)-\d+/(?:\d+|\*)
    if (!append && await target.exists()) await target.delete();
    await target.parent.create(recursive: true);

    int total;
    if (partial) {
      total = _parseContentRangeTotal(response.headers.value('content-range')) ??
          (startByte + (response.data?.contentLength ?? 0));
    } else {
      total = response.data?.contentLength ?? 0;
    }

    final source = response.data?.stream;
    if (source == null) throw StateError('Empty body');

    var written = append ? await target.length() : 0;
    final sink = target.openWrite(mode: append ? FileMode.append : FileMode.write);
    try {
      await for (final chunk in source) {
        if (token.isCancelled) break;
        sink.add(chunk);
        written += chunk.length;
        onProgress(written, total);
      }
      await sink.flush();
    } finally {
      await sink.close();
    }
    if (written == 0) throw StateError('No bytes');
    if (token.isCancelled) throw DioException(requestOptions: response.requestOptions, type: DioExceptionType.cancel);
    if (total > 0 && written != total) throw StateError('Incomplete download');
  }

  int? _parseContentRangeTotal(String? header) {
    if (header == null || header.isEmpty) return null;
    final total = header.substringAfter('/', '').trim();
    return int.tryParse(total);
  }

  Future<void> _downloadSubtitleSidecar(DownloadEntry entry, CancelToken token) async {
    final url = entry.subtitleUrl;
    if (url == null || url.trim().isEmpty) return;
    final video = File(entry.localFilePath);
    if (!await video.exists() || await video.length() == 0) return;
    final extension = url.toLowerCase().contains('.vtt') ? 'vtt' : 'srt';
    final target = _sidecarFile(entry, extension);
    if (await target.exists() && await target.length() > 0) return;
    try {
      final resp = await _dio.get<List<int>>(url, cancelToken: token, options: Options(responseType: ResponseType.bytes));
      if (!token.isCancelled && resp.statusCode == 200 && resp.data != null) {
        await target.writeAsBytes(resp.data!);
      }
    } catch (_) {}
  }

  void _updateEntry(String id, {bool persist = false, required DownloadEntry Function(DownloadEntry) transform}) {
    final index = _entries.indexWhere((e) => e.id == id);
    if (index < 0) return;
    _entries[index] = transform(_entries[index]);
    if (persist) unawaited(_persist());
    _emit();
  }

  Future<void> _persist() async {
    final arr = _entries.map((e) => e.toJson()).toList();
    await _prefs.setString(_prefsKey, jsonEncode(arr));
  }

  void _emit() => _controller.add(List<DownloadEntry>.from(_entries));

  Future<Directory> _downloadDirectory() async {
    Directory? dir;
    try {
      dir = await getExternalStorageDirectory();
    } catch (_) {}
    dir ??= await getApplicationDocumentsDirectory();
    final downloads = Directory('${dir.path}/downloads');
    if (!await downloads.exists()) await downloads.create(recursive: true);
    return downloads;
  }

  String _inferExtension(String url) {
    final path = Uri.tryParse(url)?.path.toLowerCase() ?? '';
    if (path.endsWith('.mkv')) return 'mkv';
    if (path.endsWith('.mp4')) return 'mp4';
    if (path.endsWith('.webm')) return 'webm';
    if (path.endsWith('.srt')) return 'srt';
    if (path.endsWith('.vtt')) return 'vtt';
    return 'mp4';
  }

  String _sanitizeFileName(String input) {
    var s = input.replaceAll(RegExp(r'[^a-zA-Z0-9\u0600-\u06FF_-]'), '_');
    s = s.replaceAll(RegExp(r'_+'), '_');
    s = s.trim().replaceAll(RegExp(r'^_+|_+$'), '');
    if (s.length > 42) s = s.substring(0, 42);
    if (s.isEmpty) s = 'filmcase_video';
    return s;
  }

  String _uuid() => '${DateTime.now().microsecondsSinceEpoch}_${_idSeq++}';

  Future<bool> _isMeteredNetwork() async {
    try {
      final results = await Connectivity().checkConnectivity();
      final list = results;
      final hasGood = list.any((r) {
        final s = r.toString().toLowerCase();
        return s.contains('wifi') || s.contains('ethernet');
      });
      return !hasGood;
    } catch (_) {
      return false;
    }
  }
}

bool isHlsStreamUrl(String url) => url.toLowerCase().contains('.m3u8');

extension _StringExt on String {
  String substringAfter(String delimiter, [String fallback = '']) {
    final idx = indexOf(delimiter);
    if (idx < 0) return fallback;
    return substring(idx + delimiter.length);
  }
}).firstMatch(range);
      if (match == null || int.tryParse(match[1]!) != startByte) throw StateError('Invalid content range');
    }
    if (!append && await target.exists()) await target.delete();
    await target.parent.create(recursive: true);

    int total;
    if (partial) {
      total = _parseContentRangeTotal(response.headers.value('content-range')) ??
          (startByte + (response.data?.contentLength ?? 0));
    } else {
      total = response.data?.contentLength ?? 0;
    }

    final source = response.data?.stream;
    if (source == null) throw StateError('Empty body');

    var written = append ? await target.length() : 0;
    final sink = target.openWrite(mode: append ? FileMode.append : FileMode.write);
    await for (final chunk in source) {
      if (token.isCancelled) break;
      sink.add(chunk);
      written += chunk.length;
      onProgress(written, total);
    }
    await sink.flush();
    await sink.close();
    if (written == 0) throw StateError('No bytes');
    if (token.isCancelled) throw DioException(requestOptions: response.requestOptions, type: DioExceptionType.cancel);
  }

  int? _parseContentRangeTotal(String? header) {
    if (header == null || header.isEmpty) return null;
    final total = header.substringAfter('/', '').trim();
    return int.tryParse(total);
  }

  Future<void> _downloadSubtitleSidecar(DownloadEntry entry) async {
    final url = entry.subtitleUrl;
    if (url == null || url.trim().isEmpty) return;
    final video = File(entry.localFilePath);
    if (!await video.exists() || await video.length() == 0) return;
    final extension = url.toLowerCase().contains('.vtt') ? 'vtt' : 'srt';
    final base = video.path.split(RegExp(r'[\\/]')).last.split('.').first;
    final target = File('${video.parent.path}/$base.$extension');
    if (await target.exists() && await target.length() > 0) return;
    try {
      final resp = await _dio.get<List<int>>(url, options: Options(responseType: ResponseType.bytes));
      if (resp.statusCode == 200 && resp.data != null) {
        await target.writeAsBytes(resp.data!);
      }
    } catch (_) {}
  }

  void _updateEntry(String id, {bool persist = false, required DownloadEntry Function(DownloadEntry) transform}) {
    final index = _entries.indexWhere((e) => e.id == id);
    if (index < 0) return;
    _entries[index] = transform(_entries[index]);
    if (persist) unawaited(_persist());
    _emit();
  }

  Future<void> _persist() async {
    final arr = _entries.map((e) => e.toJson()).toList();
    await _prefs.setString(_prefsKey, jsonEncode(arr));
  }

  void _emit() => _controller.add(List<DownloadEntry>.from(_entries));

  Future<Directory> _downloadDirectory() async {
    Directory? dir;
    try {
      dir = await getExternalStorageDirectory();
    } catch (_) {}
    dir ??= await getApplicationDocumentsDirectory();
    final downloads = Directory('${dir.path}/downloads');
    if (!await downloads.exists()) await downloads.create(recursive: true);
    return downloads;
  }

  String _inferExtension(String url) {
    final path = Uri.tryParse(url)?.path.toLowerCase() ?? '';
    if (path.endsWith('.mkv')) return 'mkv';
    if (path.endsWith('.mp4')) return 'mp4';
    if (path.endsWith('.webm')) return 'webm';
    if (path.endsWith('.srt')) return 'srt';
    if (path.endsWith('.vtt')) return 'vtt';
    return 'mp4';
  }

  String _sanitizeFileName(String input) {
    var s = input.replaceAll(RegExp(r'[^a-zA-Z0-9\u0600-\u06FF_-]'), '_');
    s = s.replaceAll(RegExp(r'_+'), '_');
    s = s.trim().replaceAll(RegExp(r'^_+|_+$'), '');
    if (s.length > 42) s = s.substring(0, 42);
    if (s.isEmpty) s = 'filmcase_video';
    return s;
  }

  String _uuid() => '${DateTime.now().microsecondsSinceEpoch}_${_idSeq++}';

  Future<bool> _isMeteredNetwork() async {
    try {
      final results = await Connectivity().checkConnectivity();
      final list = results;
      final hasGood = list.any((r) {
        final s = r.toString().toLowerCase();
        return s.contains('wifi') || s.contains('ethernet');
      });
      return !hasGood;
    } catch (_) {
      return false;
    }
  }
}

bool isHlsStreamUrl(String url) => url.toLowerCase().contains('.m3u8');

extension _StringExt on String {
  String substringAfter(String delimiter, [String fallback = '']) {
    final idx = indexOf(delimiter);
    if (idx < 0) return fallback;
    return substring(idx + delimiter.length);
  }
}