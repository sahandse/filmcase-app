import 'package:filmcase/core/models/filmcase_models.dart';

abstract class HomeRepository {
  Future<HomeFeed> fetchFeed();
  Future<List<Genre>> loadSiteGenres();
}
