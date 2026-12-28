import 'package:filmcase/features/actors/domain/usecases/load_actor_titles_usecase.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import 'actor_titles_state.dart';

/// مدیریت وضعیت صفحه عنوان‌های یک بازیگر.
@injectable
class ActorTitlesCubit extends Cubit<ActorTitlesState> {
  ActorTitlesCubit(this._loadTitles) : super(const ActorTitlesState());

  final LoadActorTitlesUseCase _loadTitles;
  String? _actorName;

  Future<void> open(String actorName) async {
    _actorName = actorName;
    await load();
  }

  Future<void> load() async {
    final name = _actorName;
    if (name == null) return;
    emit(state.copyWith(loading: true, failed: false));
    try {
      final titles = await _loadTitles(name);
      if (isClosed) return;
      emit(state.copyWith(titles: titles, loading: false));
    } catch (_) {
      if (isClosed) return;
      emit(state.copyWith(failed: true, loading: false));
    }
  }
}
