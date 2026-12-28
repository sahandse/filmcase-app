import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:injectable/injectable.dart';

import '../../domain/entities/actor.dart';
import '../../domain/entities/actors_snapshot.dart';
import '../../domain/repository/actors_repository.dart';
import '../datasources/actors_local_datasource.dart';
import '../datasources/actors_remote_datasource.dart';

/// پیاده‌سازی فهرست بازیگران با ذخیره فالوها روی دستگاه.
@LazySingleton(as: ActorsRepository)
class ActorsRepositoryImpl implements ActorsRepository {
  ActorsRepositoryImpl(this._remote, this._local);

  final ActorsRemoteDataSource _remote;
  final ActorsLocalDataSource _local;

  @override
  Future<ActorsSnapshot> load() async {
    final followed = _local.readFollowed();
    final raw = await _remote.fetchActors();
    return ActorsSnapshot(
      actors: raw.map(_toActor).toList(),
      followed: followed,
    );
  }

  @override
  Future<Set<String>> toggleFollow(String name) => _local.toggleFollow(name);

  @override
  Future<List<MediaTitle>> actorTitles(String actorName) async {
    final raw = await _remote.fetchActorTitles(actorName);
    return raw.map((e) => MediaTitle.fromJson(e)).toList();
  }

  Actor _toActor(Map<String, dynamic> map) => Actor(
        name: (map['name'] ?? '').toString(),
        photoUrl: (map['photo_url'] ?? '').toString(),
        bio: (map['bio'] ?? '').toString(),
        titleCount: catalogueInt(map['title_count']) ?? 0,
      );
}
