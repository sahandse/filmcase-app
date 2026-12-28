import 'package:filmcase/features/player/presentation/pages/player/controller/cubit/player_cubit.dart';
import 'package:filmcase/features/sync/domain/usecases/save_progress_usecase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockSaveProgressUseCase extends Mock implements SaveProgressUseCase {}

void main() {
  late MockSaveProgressUseCase saveProgress;
  late PlayerCubit cubit;

  setUp(() {
    saveProgress = MockSaveProgressUseCase();
    when(() => saveProgress.call(titleKey: any(named: 'titleKey'), streamUrl: any(named: 'streamUrl'), positionMs: any(named: 'positionMs'), durationMs: any(named: 'durationMs'))).thenAnswer((_) async {});
    cubit = PlayerCubit(saveProgress);
  });

  tearDown(() async {
    await cubit.close();
  });

  test('saveProgress calls usecase', () async {
    await cubit.saveProgress(titleKey: 'k', positionMs: 1000, durationMs: 2000);
    verify(() => saveProgress.call(titleKey: 'k', streamUrl: null, positionMs: 1000, durationMs: 2000)).called(1);
  });

  test('saveProgress swallows errors', () async {
    when(() => saveProgress.call(titleKey: any(named: 'titleKey'), streamUrl: any(named: 'streamUrl'), positionMs: any(named: 'positionMs'), durationMs: any(named: 'durationMs'))).thenThrow(Exception('net'));
    await cubit.saveProgress(titleKey: 'k', positionMs: 1000, durationMs: 2000);
    expect(cubit.state.saving, isFalse);
  });
}
