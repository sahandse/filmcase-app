import 'package:flutter/material.dart';

/// کادر جستجوی نام بازیگر.
class ActorsSearchField extends StatelessWidget {
  const ActorsSearchField({super.key, required this.onChanged});

  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: TextField(
        onChanged: onChanged,
        decoration: const InputDecoration(
          hintText: 'جستجوی بازیگر',
          prefixIcon: Icon(Icons.search),
          border: OutlineInputBorder(),
        ),
      ),
    );
  }
}
