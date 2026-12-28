import 'package:filmcase/features/sync/domain/entities/sync_result.dart';
import 'package:filmcase/features/sync/domain/repository/sync_repository.dart';
import 'package:filmcase/features/sync/domain/usecases/load_local_saved_count_usecase.dart';
import 'package:filmcase/features/sync/domain/usecases/sync_progress_usecase.dart';
import 'package:filmcase/features/sync/domain/usecases/sync_watchlist_usecase.dart';
import 'package:filmcase/features/sync/presentation/pages/sync/controller/cubit/sync_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockSyncRepository extends Mock implements SyncRepository {}

void main() {
  late MockSyncRepository repository;
  late SyncCubit cubit;

  setUp(() {
    repository = MockSyncRepository();
    cubit = SyncCubit(
      LoadLocalSavedCountUseCase(repository),
      SyncWatchlistUseCase(repository),
      SyncProgressUseCase(repository),
    );
  });

  tearDown(() async {
    await cubit.close();
  });

  test('loadLocalCount emits the local saved count', () async {
    when(() => repository.localSavedCount()).thenAnswer((_) async => 4);

    await cubit.loadLocalCount();

    expect(cubit.state.localCount, 4);
  });

  test('watchlist sync emits result and refreshes local count', () async {
    when(() => repository.localSavedCount()).thenAnswer((_) async => 2);
    when(() => repository.syncWatchlist(upload: true)).thenAnswer(
      (_) async => const SyncResult(
        remoteCount: 5,
        message: 'لیست تماشا با سرور همگام شد.',
      ),
    );

    await cubit.syncWatchlist(upload: true);

    expect(cubit.state.busy, isFalse);
    expect(cubit.state.remoteCount, 5);
    expect(cubit.state.localCount, 2);
    expect(cubit.state.message, 'لیست تماشا با سرور همگام شد.');
  });

  test('watchlist sync failure shows the exception message', () async {
    when(() => repository.syncWatchlist(upload: false))
        .thenThrow(Exception('ابتدا وارد حساب کاربری شوید.'));

    await cubit.syncWatchlist(upload: false);

    expect(cubit.state.busy, isFalse);
    expect(cubit.state.message, 'ابتدا وارد حساب کاربری شوید.');
  });

  test('progress sync failure shows the fixed error message', () async {
    when(() => repository.syncProgress(upload: false))
        .thenThrow(Exception('sync'));

    await cubit.syncProgress(upload: false);

    expect(cubit.state.busy, isFalse);
    expect(
      cubit.state.message,
      'همگام‌سازی موقعیت پخش ناموفق بود. اتصال و API سرور را بررسی کنید.',
    );
  });

  test('progress sync success emits count and message', () async {
    when(() => repository.syncProgress(upload: false)).thenAnswer(
      (_) async => const SyncResult(
        remoteCount: 3,
        message: 'موقعیت‌های جدید دریافت‌شده: 2. موقعیت‌های قبلی بدون تغییر باقی ماندند.',
      ),
    );

    await cubit.syncProgress(upload: false);

    expect(cubit.state.progressCount, 3);
    expect(cubit.state.message, startsWith('موقعیت‌های جدید دریافت‌شده: 2'));
  });
}
