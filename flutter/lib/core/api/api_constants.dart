class ApiConstants {
  static const String baseHost = 'https://new.filmcase.ir';

  /// Keep in step with pubspec.yaml. The server can require a newer version.
  static const String appVersion = '3.2.13';
  static const String baseApiUrl = '$baseHost/api/v1';

  static const String endpointAppConfig = '/app-config';
  static const String endpointHome = '/home';
  static const String endpointTitles = '/titles';
  static const String endpointMovies = '/titles?type=movie';
  static const String endpointSeries = '/titles?type=series';
  static const String endpointGenres = '/genres';

  static const int connectTimeoutSeconds = 15;
  static const int readTimeoutSeconds = 20;
  static const int writeTimeoutSeconds = 15;

  static const int configCacheTtlMs = 15 * 60 * 1000;
  static const int genresCacheTtlMs = 30 * 60 * 1000;
  static const int imdbCacheTtlMs = 15 * 60 * 1000;

  static const String imdbBoxOfficeUrl = 'https://www.imdb.com/chart/boxoffice/';
  static const String imdbCalendarUrl = 'https://www.imdb.com/calendar';
  static const String imdbMovieNewsUrl = 'https://www.imdb.com/news/movie';

  static const List<String> debugPresetEndpoints = [
    endpointAppConfig,
    endpointHome,
    endpointMovies,
    endpointSeries,
    endpointGenres,
  ];
}

class NavRoutes {
  static const String splash = 'splash';
  static const String home = 'home';
  static const String movies = 'movies';
  static const String series = 'series';
  static const String search = 'search';
  static const String downloads = 'downloads';
  static const String watchlist = 'watchlist';
  static const String watched = 'watched';
  static const String profile = 'profile';
  static const String settings = 'settings';
  static const String detail = 'detail';
  static const String seeAll = 'see_all';
  static const String player = 'player';
  static const String debug = 'debug';
  static const String imdbHub = 'imdb_hub';
  static const String sync = 'sync';
}

