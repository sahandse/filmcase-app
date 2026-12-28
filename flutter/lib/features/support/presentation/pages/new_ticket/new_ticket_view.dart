import 'package:filmcase/features/support/presentation/pages/new_ticket/widgets/new_ticket_form.dart';
import 'package:flutter/material.dart';

/// نمای صفحه ثبت تیکت جدید.
class NewTicketView extends StatelessWidget {
  const NewTicketView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تیکت جدید')),
      body: const NewTicketForm(),
    );
  }
}
