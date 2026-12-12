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
 test('Continue Watching dismissal preserves history and other shelf entries', () async {
  SharedPreferences.setMockInitialValues({});
  final prefs=await SharedPreferences.getInstance();
  final ep={'key':'show:1','slug':'show','duration':120000,'position':60000,'episode_label':'فصل ۱ • قسمت ۱'};
  await WatchHistory.record(prefs,ep);
  await WatchHistory.record(prefs,{'key':'movie','slug':'movie','duration':120000,'position':30000});
  expect(WatchHistory.continueMetadata(ep),'فصل ۱ • قسمت ۱ • 1 دقیقه مانده');
  expect(WatchHistory.continueMetadata({'duration':0}),isEmpty);
  await WatchHistory.dismissFromContinue(prefs,'show:1');
  expect(WatchHistory.continueWatching(prefs).map((e)=>e['key']),['movie']);
  expect(WatchHistory.read(prefs).map((e)=>e['key']),['movie','show:1']);
  expect(WatchHistory.progressForSlug(prefs,'show'),0.5);
  await WatchHistory.record(prefs,ep);
  expect(WatchHistory.continueWatching(prefs).first['key'],'show:1');
 });
}
