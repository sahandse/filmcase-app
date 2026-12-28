import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:filmcase/features/genres/data/datasources/genre_catalogue.dart';
import 'package:injectable/injectable.dart';

import '../../domain/repository/home_repository.dart';
import '../datasources/home_remote_datasource.dart';

@LazySingleton(as: HomeRepository)
class HomeRepositoryImpl implements HomeRepository {
  HomeRepositoryImpl(this._remote, this._genres);

  final HomeRemoteDataSource _remote;
  final GenreCatalogue _genres;

  @override
  Future<HomeFeed> fetchFeed() => _remote.fetchFeed();

  @override
  Future<List<Genre>> loadSiteGenres() => _genres.genres();
}
