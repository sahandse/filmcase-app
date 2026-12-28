import 'package:filmcase/core/theme/app_theme.dart';
import 'package:filmcase/features/support/domain/entities/ticket_message.dart';
import 'package:filmcase/features/support/presentation/pages/ticket_thread/controller/cubit/ticket_thread_cubit.dart';
import 'package:filmcase/features/support/presentation/pages/ticket_thread/controller/cubit/ticket_thread_state.dart';
import 'package:filmcase/features/support/presentation/pages/ticket_thread/widgets/ticket_message_bubble.dart';
import 'package:filmcase/features/support/presentation/pages/ticket_thread/widgets/ticket_reply_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// نمای گفت‌وگوی یک تیکت پشتیبانی.
class TicketThreadView extends StatelessWidget {
  const TicketThreadView({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<TicketThreadCubit>();
    return BlocBuilder<TicketThreadCubit, TicketThreadState>(
      builder: (context, state) {
        final ticket = state.ticket;
        final List<TicketMessage> messages = ticket?.messages ?? const <TicketMessage>[];
        return Scaffold(
          appBar: AppBar(title: Text(ticket?.subject ?? 'تیکت')),
          body: state.loading && ticket == null
              ? const Center(child: CircularProgressIndicator())
              : Column(children: [
                  if (ticket != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                      child: Row(children: [
                        Chip(label: Text(ticket.categoryLabel)),
                        const SizedBox(width: 8),
                        Chip(
                          label: Text(ticket.statusLabel),
                          backgroundColor: ticket.status == 'answered'
                              ? const Color(0xFF1F3D2B)
                              : (ticket.isClosed ? AppColors.surface : const Color(0xFF3D2A00)),
                        ),
                      ]),
                    ),
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: cubit.load,
                      child: ListView(padding: const EdgeInsets.all(16), children: [
                        if (state.error != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Text(state.error!, style: const TextStyle(color: Colors.redAccent)),
                          ),
                        for (final m in messages) TicketMessageBubble(message: m),
                      ]),
                    ),
                  ),
                  if (ticket?.isClosed == true)
                    const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('این تیکت بسته شده است.', style: TextStyle(color: AppColors.muted)),
                    )
                  else
                    const TicketReplyBar(),
                ]),
        );
      },
    );
  }
}
