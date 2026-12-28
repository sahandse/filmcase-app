import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:injectable/injectable.dart';

import '../../domain/repository/reels_repository.dart';
import '../datasources/reels_remote_datasource.dart';

/// پیاده‌سازی بارگذاری تیزرها.
@LazySingleton(as: ReelsRepository)
class ReelsRepositoryImpl implements ReelsRepository {
  ReelsRepositoryImpl(this._remote);

  final ReelsRemoteDataSource _remote;

  @override
  Future<List<MediaTitle>> load() => _remote.load();
}
