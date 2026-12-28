import 'package:filmcase/features/support/domain/entities/support_ticket_summary.dart';
import 'package:filmcase/features/support/domain/usecases/is_support_logged_in_usecase.dart';
import 'package:filmcase/features/support/domain/usecases/load_support_tickets_usecase.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import 'support_state.dart';

/// مدیریت وضعیت فهرست تیکت‌های پشتیبانی.
@injectable
class SupportCubit extends Cubit<SupportState> {
  SupportCubit(this._isLoggedIn, this._loadTickets) : super(const SupportState());

  final IsSupportLoggedInUseCase _isLoggedIn;
  final LoadSupportTicketsUseCase _loadTickets;

  Future<void> load() async {
    emit(state.copyWith(loading: true, clearError: true));
    try {
      final loggedIn = await _isLoggedIn();
      final List<SupportTicketSummary> tickets =
          loggedIn ? await _loadTickets() : const <SupportTicketSummary>[];
      if (isClosed) return;
      emit(state.copyWith(loading: false, loggedIn: loggedIn, tickets: tickets));
    } catch (e) {
      if (isClosed) return;
      emit(state.copyWith(loading: false, error: e.toString().replaceFirst('Exception: ', '')));
    }
  }
}
