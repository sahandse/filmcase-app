import 'package:filmcase/core/theme/app_theme.dart';
import 'package:filmcase/features/settings/release_links.dart';
import 'package:filmcase/features/support/presentation/pages/new_ticket/new_ticket_page.dart';
import 'package:filmcase/features/support/presentation/pages/support/controller/cubit/support_cubit.dart';
import 'package:filmcase/features/support/presentation/pages/support/controller/cubit/support_state.dart';
import 'package:filmcase/features/support/presentation/pages/support/widgets/support_error_card.dart';
import 'package:filmcase/features/support/presentation/pages/support/widgets/support_guest_card.dart';
import 'package:filmcase/features/support/presentation/pages/support/widgets/support_ticket_card.dart';
import 'package:filmcase/features/support/presentation/pages/ticket_thread/ticket_thread_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// نمای صفحه فهرست تیکت‌های پشتیبانی.
class SupportView extends StatelessWidget {
  const SupportView({super.key});

  Future<void> _openNewTicket(BuildContext context, bool loggedIn) async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => NewTicketPage(loggedIn: loggedIn)),
    );
    if (created == true && context.mounted) context.read<SupportCubit>().load();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SupportCubit>();
    return BlocBuilder<SupportCubit, SupportState>(
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(title: const Text('پشتیبانی'), actions: [
            IconButton(tooltip: 'تازه‌سازی', onPressed: cubit.load, icon: const Icon(Icons.refresh)),
          ]),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _openNewTicket(context, state.loggedIn),
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.onPrimary,
            icon: const Icon(Icons.add_comment_outlined),
            label: const Text('تیکت جدید'),
          ),
          body: state.loading
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: cubit.load,
                  child: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 96), children: [
                    if (state.error != null) SupportErrorCard(message: state.error!, onRetry: cubit.load),
                    if (!state.loggedIn)
                      SupportGuestCard(
                        onNewTicket: () => _openNewTicket(context, state.loggedIn),
                        onLogin: () => context.push('/auth'),
                      ),
                    if (state.loggedIn && state.tickets.isEmpty && state.error == null)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 48),
                        child: Column(children: [
                          Icon(Icons.mark_chat_unread_outlined, size: 56, color: AppColors.muted),
                          SizedBox(height: 12),
                          Text('هنوز تیکتی ثبت نکرده‌اید', style: TextStyle(color: AppColors.muted)),
                        ]),
                      ),
                    if (state.loggedIn)
                      for (final ticket in state.tickets) ...[
                        SupportTicketCard(
                          ticket: ticket,
                          onTap: () async {
                            await Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => TicketThreadPage(ticketId: ticket.id)),
                            );
                            cubit.load();
                          },
                        ),
                        const SizedBox(height: 8),
                      ],
                    const SizedBox(height: 8),
                    Center(
                      child: TextButton.icon(
                        onPressed: () => openReleaseLink(context, 'https://new.filmcase.ir'),
                        icon: const Icon(Icons.language, size: 18),
                        label: const Text('رفتن به سایت فیلم کیس'),
                      ),
                    ),
                  ]),
                ),
        );
      },
    );
  }
}
