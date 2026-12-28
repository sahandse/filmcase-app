import 'package:filmcase/features/support/presentation/pages/title_request/widgets/title_request_form.dart';
import 'package:flutter/material.dart';

/// نمای صفحه درخواست فیلم و سریال.
class TitleRequestView extends StatelessWidget {
  const TitleRequestView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('درخواست فیلم و سریال')),
      body: const TitleRequestForm(),
    );
  }
}
