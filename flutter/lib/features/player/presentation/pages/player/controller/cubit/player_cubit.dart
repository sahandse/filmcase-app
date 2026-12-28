import 'package:filmcase/features/sync/domain/usecases/save_progress_usecase.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import 'player_state.dart';

@injectable
class PlayerCubit extends Cubit<PlayerState> {
  PlayerCubit(this._saveProgress) : super(const PlayerState());

  final SaveProgressUseCase _saveProgress;

  Future<void> saveProgress({
    required String titleKey,
    String? streamUrl,
    required int positionMs,
    required int durationMs,
  }) async {
    try {
      await _saveProgress(titleKey: titleKey, streamUrl: streamUrl, positionMs: positionMs, durationMs: durationMs);
    } catch (_) {}
  }
}
