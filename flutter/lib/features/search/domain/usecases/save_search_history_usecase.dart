import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

@lazySingleton
class SaveSearchHistoryUseCase {
  SaveSearchHistoryUseCase(this._prefs);

  final SharedPreferences _prefs;

  static const key = 'filmcase_search_history';

  Future<void> call(List<String> values) async {
    await _prefs.setStringList(key, values);
  }
}
