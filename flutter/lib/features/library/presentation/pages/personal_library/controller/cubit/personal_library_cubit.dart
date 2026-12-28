import 'dart:async';

import 'package:filmcase/features/library/domain/usecases/load_personal_library_usecase.dart';
import 'package:filmcase/features/library/domain/usecases/watch_library_changes_usecase.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import 'personal_library_state.dart';

/// مدیریت وضعیت صفحه کتابخانه شخصی.
@injectable
class PersonalLibraryCubit extends Cubit<PersonalLibraryState> {
  PersonalLibraryCubit(
    this._load,
    WatchLibraryChangesUseCase changes,
  ) : super(const PersonalLibraryState()) {
    _subscription = changes().listen((_) => load());
  }

  final LoadPersonalLibraryUseCase _load;
  StreamSubscription<void>? _subscription;

  Future<void> load() async {
    final snapshot = await _load();
    if (isClosed) return;
    emit(state.copyWith(
      entries: snapshot.entries,
      savedCount: snapshot.savedCount,
      loading: false,
    ));
  }

  void selectActive() {
    if (state.tab == 1) return;
    emit(state.copyWith(tab: 1));
  }

  void selectFinished() {
    if (state.tab == 2) return;
    emit(state.copyWith(tab: 2));
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
