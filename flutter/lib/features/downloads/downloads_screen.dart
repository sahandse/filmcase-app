import 'package:flutter/material.dart';

class DownloadsScreen extends StatelessWidget {
  const DownloadsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('دانلودها')),
      body: const Center(child: Text('دانلودی وجود ندارد')),
    );
  }
}
