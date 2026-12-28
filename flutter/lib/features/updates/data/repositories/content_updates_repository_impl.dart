import 'dart:convert';

import 'package:filmcase/core/family/family_mode.dart';
import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:injectable/injectable.dart';

import '../../domain/repository/content_updates_repository.dart';
import '../datasources/content_updates_remote_datasource.dart';

/// ساخت فهرست بروزرسانی‌ها از فید خانه با رعایت حالت کودک.
@LazySingleton(as: ContentUpdatesRepository)
class ContentUpdatesRepositoryImpl implements ContentUpdatesRepository {
  ContentUpdatesRepositoryImpl(this._remote);

  final ContentUpdatesRemoteDataSource _remote;

  @override
  Future<List<MediaTitle>> loadUpdates({int limit = 100}) async {
    final raw = await _remote.fetchHomeRaw();
    final feed = HomeFeed.fromJson(jsonDecode(raw));
    final all = <MediaTitle>[
      ...feed.banners,
      ...feed.sections.expand((section) => section.items),
    ];
    // Use actual catalogue update timestamps; never infer a new audio track from presence alone.
    return recentlyUpdatedTitles(all.where(FamilyMode.allows), limit: limit);
  }
}
