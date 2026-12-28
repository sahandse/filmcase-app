import 'dart:convert';

import 'package:filmcase/core/storage/auth_storage.dart';
import 'package:filmcase/features/auth/domain/repository/auth_repository.dart';
import 'package:filmcase/core/models/download_models.dart';
import 'package:filmcase/features/downloads/download_repository.dart';
import 'package:filmcase/features/profile/presentation/pages/profile/controller/cubit/profile_cubit.dart';
import 'package:filmcase/features/profile/presentation/pages/profile/controller/cubit/profile_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

class MockAuthStorage extends Mock implements AuthStorage {}

class MockSharedPreferences extends Mock implements SharedPreferences {}

class MockDownloadRepository extends Mock implements DownloadRepository {}

void main() {
  late MockAuthRepository auth;
  late MockAuthStorage storage;
  late MockSharedPreferences prefs;
  late MockDownloadRepository downloads;
  late ProfileCubit cubit;

  setUp(() {
    auth = MockAuthRepository();
    storage = MockAuthStorage();
    prefs = MockSharedPreferences();
    downloads = MockDownloadRepository();

    when(() => auth.isLoggedIn()).thenAnswer((_) async => false);
    when(() => storage.readToken()).thenAnswer((_) async => null);
    when(() => storage.readUserJson()).thenReturn(null);
    when(() => downloads.downloads).thenAnswer((_) => Stream<List<DownloadEntry>>.empty());
    when(() => downloads.current).thenReturn(const <DownloadEntry>[]);
    when(() => downloads.loadPersistedAndSync()).thenAnswer((_) async {});
    when(() => prefs.getStringList('filmcase_saved_titles')).thenReturn(const <String>[]);

    cubit = ProfileCubit(auth, storage, prefs, downloads);
  });

  tearDown(() async {
    await cubit.close();
  });

  test('load sets loading false for guest', () async {
    await cubit.load();
    expect(cubit.state.loading, isFalse);
    expect(cubit.state.loggedIn, isFalse);
  });

  test('load reads saved user name', () async {
    when(() => auth.isLoggedIn()).thenAnswer((_) async => true);
    when(() => auth.me()).thenAnswer((_) async {});
    when(() => storage.readToken()).thenAnswer((_) async => 'tok');
    when(() => storage.readUserJson()).thenReturn(jsonEncode({'name': 'علی', 'email': 'a@b.com'}));
    await cubit.load();
    expect(cubit.state.loading, isFalse);
    expect(cubit.state.loggedIn, isTrue);
    expect(cubit.state.name, 'علی');
    expect(cubit.state.email, 'a@b.com');
  });
}
