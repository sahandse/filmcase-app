import 'package:filmcase/core/di/injection_container.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../player_view.dart';
import 'controller/cubit/player_cubit.dart';

class PlayerPage extends StatelessWidget {
  const PlayerPage({super.key, this.url, this.title, this.sources = const [], this.mediaKey, this.slug, this.poster, this.nextAvailable = false});

  final String? url;
  final String? title;
  final String? mediaKey;
  final String? slug;
  final String? poster;
  final bool nextAvailable;
  final List<Map<String, dynamic>> sources;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<PlayerCubit>(),
      child: PlayerView(url: url, title: title, sources: sources, mediaKey: mediaKey, slug: slug, poster: poster, nextAvailable: nextAvailable),
    );
  }
}
