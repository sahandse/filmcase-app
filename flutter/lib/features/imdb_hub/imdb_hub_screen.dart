import 'package:flutter/material.dart';

class ImdbHubScreen extends StatelessWidget {
  const ImdbHubScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('IMDb')),
      body: const Center(child: Text('هاب IMDb')),
    );
  }
}
