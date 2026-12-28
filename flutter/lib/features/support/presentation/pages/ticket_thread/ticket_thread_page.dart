import 'package:filmcase/core/di/injection_container.dart';
import 'package:filmcase/features/support/presentation/pages/ticket_thread/controller/cubit/ticket_thread_cubit.dart';
import 'package:filmcase/features/support/presentation/pages/ticket_thread/ticket_thread_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// پوسته صفحه گفت‌وگوی یک تیکت.
class TicketThreadPage extends StatelessWidget {
  const TicketThreadPage({super.key, required this.ticketId});

  final int ticketId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<TicketThreadCubit>()..open(ticketId),
      child: const TicketThreadView(),
    );
  }
}
