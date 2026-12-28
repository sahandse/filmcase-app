import 'package:filmcase/features/support/domain/usecases/submit_title_request_usecase.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import 'title_request_state.dart';

/// مدیریت وضعیت فرم درخواست افزودن فیلم یا سریال.
@injectable
class TitleRequestCubit extends Cubit<TitleRequestState> {
  TitleRequestCubit(this._submit) : super(const TitleRequestState());

  final SubmitTitleRequestUseCase _submit;

  void setType(String value) {
    if (state.busy) return;
    emit(state.copyWith(type: value));
  }

  Future<bool> submit({
    required String name,
    required String imdb,
    required String notes,
  }) async {
    if (state.busy) return false;
    final cleanName = name.trim();
    if (cleanName.length < 2) {
      emit(state.copyWith(error: 'نام فیلم یا سریال را کامل‌تر بنویسید'));
      return false;
    }
    final cleanImdb = imdb.trim();
    if (cleanImdb.isNotEmpty && !RegExp(r'^tt\d{5,10}$', caseSensitive: false).hasMatch(cleanImdb)) {
      emit(state.copyWith(error: 'شناسه IMDb باید مثل tt1234567 باشد یا خالی بماند'));
      return false;
    }
    emit(state.copyWith(busy: true, clearError: true, done: false));
    try {
      final cleanNotes = notes.trim();
      await _submit(
        name: cleanName,
        type: state.type,
        imdbId: cleanImdb.isEmpty ? null : cleanImdb.toLowerCase(),
        notes: cleanNotes.isEmpty ? null : cleanNotes,
      );
      if (isClosed) return false;
      emit(state.copyWith(busy: false, done: true));
      return true;
    } catch (e) {
      if (isClosed) return false;
      emit(state.copyWith(busy: false, error: e.toString().replaceFirst('Exception: ', '')));
      return false;
    }
  }
}
