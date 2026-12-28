import 'package:filmcase/features/actors/domain/usecases/load_actors_usecase.dart';
import 'package:filmcase/features/actors/domain/usecases/toggle_followed_actor_usecase.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import 'actors_state.dart';

/// مدیریت وضعیت صفحه فهرست بازیگران.
@injectable
class ActorsCubit extends Cubit<ActorsState> {
  ActorsCubit(this._loadActors, this._toggleFollow)
      : super(const ActorsState());

  final LoadActorsUseCase _loadActors;
  final ToggleFollowedActorUseCase _toggleFollow;

  Future<void> load() async {
    emit(state.copyWith(loading: true, failed: false));
    try {
      final snapshot = await _loadActors();
      if (isClosed) return;
      emit(state.copyWith(
        actors: snapshot.actors,
        followed: snapshot.followed,
        loading: false,
      ));
    } catch (_) {
      if (isClosed) return;
      emit(state.copyWith(failed: true, loading: false));
    }
  }

  void setQuery(String query) {
    if (query == state.query) return;
    emit(state.copyWith(query: query));
  }

  Future<void> toggleFollow(String name) async {
    final followed = await _toggleFollow(name);
    if (isClosed) return;
    emit(state.copyWith(followed: followed));
  }
}
