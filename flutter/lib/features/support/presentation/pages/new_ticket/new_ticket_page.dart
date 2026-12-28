import 'package:filmcase/core/di/injection_container.dart';
import 'package:filmcase/features/support/presentation/pages/new_ticket/controller/cubit/new_ticket_cubit.dart';
import 'package:filmcase/features/support/presentation/pages/new_ticket/new_ticket_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// پوسته صفحه ثبت تیکت جدید.
class NewTicketPage extends StatelessWidget {
  const NewTicketPage({super.key, required this.loggedIn});

  final bool loggedIn;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<NewTicketCubit>()..configure(loggedIn: loggedIn),
      child: const NewTicketView(),
    );
  }
}
