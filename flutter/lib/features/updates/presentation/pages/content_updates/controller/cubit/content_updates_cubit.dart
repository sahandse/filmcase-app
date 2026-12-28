import 'package:filmcase/core/family/family_mode.dart';
import 'package:filmcase/features/updates/domain/usecases/load_content_updates_usecase.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import 'content_updates_state.dart';

/// مدیریت وضعیت صفحه مرکز بروزرسانی.
@injectable
class ContentUpdatesCubit extends Cubit<ContentUpdatesState> {
  ContentUpdatesCubit(this._loadUpdates) : super(const ContentUpdatesState());

  final LoadContentUpdatesUseCase _loadUpdates;

  Future<void> load() async {
    if (FamilyMode.enabled.value) return;
    emit(state.copyWith(loading: true, failed: false));
    try {
      final rows = await _loadUpdates();
      if (isClosed || FamilyMode.enabled.value) return;
      emit(state.copyWith(rows: rows, loading: false));
    } catch (_) {
      if (isClosed) return;
      emit(state.copyWith(loading: false, failed: true));
    }
  }

  void selectType(String type) {
    if (type == state.type) return;
    emit(state.copyWith(type: type));
  }
}
