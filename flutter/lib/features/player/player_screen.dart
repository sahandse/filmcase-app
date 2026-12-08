import 'package:flutter/material.dart';

class PlayerScreen extends StatelessWidget {
  const PlayerScreen({super.key, this.url});
  final String? url;
  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: Text('Player')));
}
