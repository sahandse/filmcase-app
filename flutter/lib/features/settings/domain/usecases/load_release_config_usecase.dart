import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:injectable/injectable.dart';

import '../../release_links.dart';

/// Loads the remote release configuration.
@lazySingleton
class LoadReleaseConfigUseCase {
  const LoadReleaseConfigUseCase();

  Future<AppConfig> call() => loadReleaseConfig();
}
