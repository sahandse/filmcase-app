import 'package:filmcase/features/support/presentation/pages/ticket_thread/controller/cubit/ticket_thread_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// نوار نوشتن و ارسال پاسخ در گفت‌وگوی تیکت.
class TicketReplyBar extends StatefulWidget {
  const TicketReplyBar({super.key});

  @override
  State<TicketReplyBar> createState() => _TicketReplyBarState();
}

class _TicketReplyBarState extends State<TicketReplyBar> {
  final _reply = TextEditingController();

  @override
  void dispose() {
    _reply.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final ok = await context.read<TicketThreadCubit>().send(_reply.text);
    if (ok && mounted) _reply.clear();
  }

  @override
  Widget build(BuildContext context) {
    final sending = context.select<TicketThreadCubit, bool>((c) => c.state.sending);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Row(children: [
          Expanded(
            child: TextField(
              controller: _reply,
              enabled: !sending,
              minLines: 1,
              maxLines: 4,
              decoration: const InputDecoration(hintText: 'پاسخ خود را بنویسید...'),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            onPressed: sending ? null : _send,
            icon: sending
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.send_rounded),
          ),
        ]),
      ),
    );
  }
}
