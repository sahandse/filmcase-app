import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';

import 'injection_container.config.dart';

/// Global service locator. All registrations come from injectable annotations.
final GetIt sl = GetIt.instance;

/// Builds the dependency graph. Call once at app startup.
@InjectableInit(
  initializerName: 'init',
  preferRelativeImports: true,
  asExtension: true,
)
Future<void> configureDependencies() async {
  await sl.init();
}
