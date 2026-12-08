import 'package:flutter/material.dart';

class DetailScreen extends StatelessWidget {
  const DetailScreen({super.key, this.slug});
  final String? slug;
  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: Text('Detail')));
}
