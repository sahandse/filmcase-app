import 'package:filmcase/features/support/domain/usecases/load_ticket_thread_usecase.dart';
import 'package:filmcase/features/support/domain/usecases/send_ticket_message_usecase.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import 'ticket_thread_state.dart';

/// مدیریت وضعیت گفت‌وگوی یک تیکت پشتیبانی.
@injectable
class TicketThreadCubit extends Cubit<TicketThreadState> {
  TicketThreadCubit(this._loadTicket, this._sendMessage) : super(const TicketThreadState());

  final LoadTicketThreadUseCase _loadTicket;
  final SendTicketMessageUseCase _sendMessage;
  int _ticketId = 0;

  void open(int ticketId) {
    _ticketId = ticketId;
    load();
  }

  Future<void> load() async {
    emit(state.copyWith(loading: true, clearError: true));
    try {
      final ticket = await _loadTicket(_ticketId);
      if (isClosed) return;
      emit(state.copyWith(loading: false, ticket: ticket ?? state.ticket));
    } catch (e) {
      if (isClosed) return;
      emit(state.copyWith(loading: false, error: e.toString().replaceFirst('Exception: ', '')));
    }
  }

  Future<bool> send(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || state.sending) return false;
    emit(state.copyWith(sending: true, clearError: true));
    try {
      final ticket = await _sendMessage(_ticketId, trimmed);
      if (isClosed) return false;
      emit(state.copyWith(sending: false, ticket: ticket ?? state.ticket));
      return true;
    } catch (e) {
      if (isClosed) return false;
      emit(state.copyWith(sending: false, error: e.toString().replaceFirst('Exception: ', '')));
      return false;
    }
  }
}
