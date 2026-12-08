import 'dart:io';

import 'package:chewie/chewie.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key, this.url});
  final String? url;
  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  VideoPlayerController? _vp;
  ChewieController? _chewie;
  String? _error;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final url = widget.url?.trim() ?? '';
    if (url.isEmpty) {
      if (mounted) setState(() => _error = 'آدرس پخش معتبر نیست');
      return;
    }
    VideoPlayerController? controller;
    try {
      if (url.startsWith('/') || url.startsWith('file:')) {
        controller = VideoPlayerController.file(File(url.replaceFirst('file://', '')));
      } else {
        controller = VideoPlayerController.networkUrl(Uri.parse(url));
      }
      await controller.initialize();
      final chewie = ChewieController(
        videoPlayerController: controller,
        autoPlay: true,
        looping: false,
      );
      if (!mounted) {
        chewie.dispose();
        await controller.dispose();
        return;
      }
      setState(() {
        _vp = controller;
        _chewie = chewie;
      });
    } catch (e) {
      await controller?.dispose();
      if (!mounted) return;
      setState(() => _error = 'خطا در بارگذاری ویدیو: $e');
    }
  }

  @override
  void dispose() {
    _chewie?.dispose();
    _vp?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(backgroundColor: Colors.black),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              _error!,
              style: const TextStyle(color: Colors.white),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }
    if (_chewie == null) {
      return Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(backgroundColor: Colors.black),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(child: Chewie(controller: _chewie!)),
    );
  }
}
