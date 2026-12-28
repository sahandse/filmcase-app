import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:filmcase/features/genres/domain/usecases/load_genre_archive_usecase.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import 'genre_archive_state.dart';

/// مدیریت وضعیت صفحه آرشیو ژانر با صفحه‌بندی.
@injectable
class GenreArchiveCubit extends Cubit<GenreArchiveState> {
  GenreArchiveCubit(this._loadPage) : super(const GenreArchiveState());

  final LoadGenreArchiveUseCase _loadPage;
  Genre? _genre;

  Future<void> open(Genre genre) async {
    _genre = genre;
    await load();
  }

  Future<void> load({bool append = false}) async {
    final genre = _genre;
    if (genre == null) return;
    if (append && (state.loading || state.next == null)) return;
    final url = append ? state.next : null;
    emit(state.copyWith(
      loading: true,
      failed: false,
      items: append ? null : const {},
      visited: append ? null : const {},
      clearNext: !append,
      clearTotal: !append,
    ));
    try {
      final result = await _loadPage(genre, type: state.type, nextUrl: url);
      if (isClosed) return;
      final visited = Set<String>.from(state.visited);
      if (url != null) visited.add(url);
      final items = Map<String, MediaTitle>.from(append ? state.items : const {});
      for (final title in result.items) {
        final id = title.slug ?? title.id?.toString();
        if (id != null) items[id] = title;
      }
      var next = result.nextUrl;
      if (next != null && visited.contains(next)) next = null;
      emit(state.copyWith(
        items: items,
        visited: visited,
        next: next,
        clearNext: next == null,
        total: result.total ?? state.total,
        loading: false,
      ));
    } catch (_) {
      if (isClosed) return;
      emit(state.copyWith(loading: false, failed: true));
    }
  }

  Future<void> selectType(String type) async {
    if (type == state.type) return;
    emit(state.copyWith(type: type));
    await load();
  }
}
