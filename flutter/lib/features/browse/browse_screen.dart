import 'package:flutter/material.dart';

class BrowseScreen extends StatelessWidget {
  const BrowseScreen({super.key, this.type});
  final String? type;
  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: Text('Browse')));
}
