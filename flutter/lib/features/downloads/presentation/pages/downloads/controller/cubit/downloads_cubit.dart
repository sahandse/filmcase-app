import 'dart:async';

import 'package:filmcase/core/models/download_models.dart';
import 'package:filmcase/features/downloads/download_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import 'downloads_state.dart';

@injectable
class DownloadsCubit extends Cubit<DownloadsState> {
  DownloadsCubit(this._repository) : super(const DownloadsState()) {
    _subscription = _repository.downloads.listen((entries) {
      if (isClosed) return;
      emit(state.copyWith(entries: entries, loading: false));
    });
  }

  final DownloadRepository _repository;
  StreamSubscription<List<DownloadEntry>>? _subscription;

  DownloadRepository get repository => _repository;

  Future<void> load() async {
    emit(state.copyWith(loading: true));
    await _repository.loadPersistedAndSync();
    if (isClosed) return;
    emit(state.copyWith(entries: _repository.current, loading: false));
  }

  void setFilter(DownloadListFilter filter) {
    if (filter == state.filter) return;
    emit(state.copyWith(filter: filter));
  }

  void setQuery(String query) {
    emit(state.copyWith(query: query));
  }

  Future<void> sync() async {
    await _repository.syncStatuses();
  }

  void pause(DownloadEntry entry) => _repository.pauseDownload(entry);
  void resume(DownloadEntry entry) => _repository.resumeDownload(entry);
  Future<void> retry(DownloadEntry entry) async => _repository.retryDownload(entry);
  Future<void> delete(DownloadEntry entry) async => _repository.deleteDownload(entry);

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
