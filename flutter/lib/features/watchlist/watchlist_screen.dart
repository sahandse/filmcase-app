import 'package:flutter/material.dart';

class WatchlistScreen extends StatelessWidget {
  const WatchlistScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('لیست تماشا')),
      body: const Center(child: Text('لیست تماشای شما خالی است')),
    );
  }
}
