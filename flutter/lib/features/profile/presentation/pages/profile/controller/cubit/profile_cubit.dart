import 'dart:convert';

import 'package:filmcase/core/models/download_models.dart';
import 'package:filmcase/core/storage/auth_storage.dart';
import 'package:filmcase/features/auth/domain/repository/auth_repository.dart';
import 'package:filmcase/features/downloads/download_repository.dart';
import 'package:filmcase/features/tv/tv_catalog.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'profile_state.dart';

@injectable
class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit(
    this._auth,
    this._storage,
    this._prefs,
    this._downloads,
  ) : super(const ProfileState());

  final AuthRepository _auth;
  final AuthStorage _storage;
  final SharedPreferences _prefs;
  final DownloadRepository _downloads;

  Future<void> load() async {
    emit(state.copyWith(loading: true));
    if (await _auth.isLoggedIn()) {
      try {
        await _auth.me();
      } catch (_) {}
    }
    final token = await _storage.readToken();
    if (!TvDevice.active) await _downloads.loadPersistedAndSync();
    final raw = _storage.readUserJson();
    String? name;
    String? email;
    String? birthdate;
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          name = decoded['name']?.toString();
          email = decoded['email']?.toString();
          birthdate = decoded['birthdate']?.toString();
        }
      } catch (_) {}
    }
    emit(state.copyWith(
      loading: false,
      savedCount: (_prefs.getStringList('filmcase_saved_titles') ?? []).length,
      downloadCount: _downloads.current.where((e) => e.status == DownloadStatus.completed).length,
      loggedIn: token != null && token.isNotEmpty,
      name: (name != null && name.isNotEmpty) ? name : null,
      clearName: name == null || name.isEmpty,
      email: (email != null && email.isNotEmpty) ? email : null,
      clearEmail: email == null || email.isEmpty,
      birthdate: (birthdate != null && birthdate.isNotEmpty) ? birthdate : null,
      clearBirthdate: birthdate == null || birthdate.isEmpty,
    ));
  }

  Future<void> editName(String name) async {
    final user = await _auth.updateProfile(name: name);
    emit(state.copyWith(
      name: user.name.isNotEmpty ? user.name : name,
    ));
  }

  Future<void> saveBirthdate(String iso) async {
    await _auth.saveBirthdate(iso);
    emit(state.copyWith(birthdate: iso));
  }

  Future<void> logout() async {
    await _auth.logout();
    await load();
  }
}
