import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

@lazySingleton
class LoadSearchHistoryUseCase {
  LoadSearchHistoryUseCase(this._prefs);

  final SharedPreferences _prefs;

  static const key = 'filmcase_search_history';

  List<String> call() => _prefs.getStringList(key) ?? const <String>[];
}
