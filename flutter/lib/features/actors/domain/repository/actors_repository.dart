import 'package:filmcase/core/models/filmcase_models.dart';

import '../entities/actors_snapshot.dart';

/// قرارداد فهرست بازیگران و فالو کردن آن‌ها.
abstract class ActorsRepository {
  Future<ActorsSnapshot> load();

  Future<Set<String>> toggleFollow(String name);

  Future<List<MediaTitle>> actorTitles(String actorName);
}
