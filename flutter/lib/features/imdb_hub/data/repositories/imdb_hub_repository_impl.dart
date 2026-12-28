import 'package:injectable/injectable.dart';

import '../../domain/repository/imdb_hub_repository.dart';
import '../datasources/imdb_hub_remote_datasource.dart';

@LazySingleton(as: ImdbHubRepository)
class ImdbHubRepositoryImpl implements ImdbHubRepository {
  ImdbHubRepositoryImpl(this._remote);

  final ImdbHubRemoteDataSource _remote;

  @override
  Future<ImdbHubResult> load(int tab, {bool refresh = false}) async {
    final (cached, cachedAt) = await _remote.readCache(tab);
    if (cached.isNotEmpty && cachedAt != null && !refresh && DateTime.now().difference(cachedAt) < const Duration(minutes: 15)) {
      return ImdbHubResult(rows: cached, cached: true, updated: cachedAt);
    }
    try {
      final rows = await _remote.fetchRows(tab);
      final now = DateTime.now();
      await _remote.writeCache(tab, rows);
      return ImdbHubResult(rows: rows, cached: false, updated: now);
    } catch (_) {
      return ImdbHubResult(rows: cached, cached: cached.isNotEmpty, updated: cachedAt);
    }
  }
}
