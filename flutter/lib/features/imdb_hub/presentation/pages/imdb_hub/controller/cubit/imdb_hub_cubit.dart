import 'package:filmcase/features/imdb_hub/domain/usecases/load_imdb_hub_usecase.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import 'imdb_hub_state.dart';

@injectable
class ImdbHubCubit extends Cubit<ImdbHubState> {
  ImdbHubCubit(this._load) : super(const ImdbHubState());

  final LoadImdbHubUseCase _load;

  void initTab(int tab) {
    final clamped = tab.clamp(0, 2);
    emit(ImdbHubState(tab: clamped, loading: true));
  }

  Future<void> load({bool refresh = false}) async {
    final gen = state.tab;
    emit(state.copyWith(loading: true, clearError: true));
    try {
      final result = await _load(state.tab, refresh: refresh);
      if (state.tab != gen) return;
      emit(state.copyWith(
        rows: result.rows,
        cached: result.cached,
        updated: result.updated,
        clearUpdated: result.updated == null,
        loading: false,
        clearError: true,
      ));
      if (result.rows.isEmpty && !result.cached) {
        emit(state.copyWith(error: 'دریافت اطلاعات سینمایی امکان‌پذیر نبود.', loading: false));
      }
    } catch (_) {
      emit(state.copyWith(loading: false, error: 'دریافت اطلاعات سینمایی امکان‌پذیر نبود.'));
    }
  }

  void setTab(int tab) {
    if (state.tab == tab) return;
    emit(ImdbHubState(tab: tab, loading: true));
    load();
  }

  void setCalendarQuery(String value) => emit(state.copyWith(calendarQuery: value));
}
