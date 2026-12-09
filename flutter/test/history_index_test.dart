import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:filmcase/features/history/watch_history.dart';
void main(){
 TestWidgetsFlutterBinding.ensureInitialized();
 test('poster progress index updates after writes and clears',()async{
  SharedPreferences.setMockInitialValues({});
  final prefs=await SharedPreferences.getInstance();
  expect(WatchHistory.progressForSlug(prefs,'movie'),0);
  await WatchHistory.record(prefs,{'key':'movie','slug':'movie','duration':100,'position':40});
  expect(WatchHistory.progressForSlug(prefs,'movie'),.4);
  await WatchHistory.record(prefs,{'key':'movie','slug':'movie','duration':100,'position':100,'completed':true});
  expect(WatchHistory.progressForSlug(prefs,'movie'),0);
  await WatchHistory.clear(prefs);
  expect(WatchHistory.progressForSlug(prefs,'movie'),0);
 });
}
