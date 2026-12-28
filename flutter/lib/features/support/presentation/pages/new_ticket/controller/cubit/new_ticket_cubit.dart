import 'package:filmcase/features/support/domain/usecases/create_support_ticket_usecase.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import 'new_ticket_state.dart';

/// مدیریت وضعیت فرم ثبت تیکت جدید.
@injectable
class NewTicketCubit extends Cubit<NewTicketState> {
  NewTicketCubit(this._createTicket) : super(const NewTicketState());

  final CreateSupportTicketUseCase _createTicket;

  void configure({required bool loggedIn}) {
    emit(state.copyWith(loggedIn: loggedIn));
  }

  void setCategory(String value) {
    if (state.busy) return;
    emit(state.copyWith(category: value));
  }

  Future<bool> submit({
    required String subject,
    required String message,
    String? contact,
  }) async {
    if (state.busy) return false;
    final cleanSubject = subject.trim();
    final cleanMessage = message.trim();
    if (cleanSubject.length < 3) {
      emit(state.copyWith(error: 'موضوع را کامل‌تر بنویسید'));
      return false;
    }
    if (cleanMessage.length < 5) {
      emit(state.copyWith(error: 'متن پیام را کامل‌تر بنویسید'));
      return false;
    }
    emit(state.copyWith(busy: true, clearError: true));
    try {
      final cleanContact = contact?.trim() ?? '';
      await _createTicket(
        category: state.category,
        subject: cleanSubject,
        message: cleanMessage,
        contact: state.loggedIn || cleanContact.isEmpty ? null : cleanContact,
      );
      if (isClosed) return false;
      emit(state.copyWith(busy: false));
      return true;
    } catch (e) {
      if (isClosed) return false;
      emit(state.copyWith(busy: false, error: e.toString().replaceFirst('Exception: ', '')));
      return false;
    }
  }
}
