import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

Widget buildHeroVideoBackgroundImpl({required String src}) {
  return _HeroVideoBackground(videoAssetPath: 'assets/videos/valcorecord.mp4');
}

class _HeroVideoBackground extends StatefulWidget {
  const _HeroVideoBackground({required this.videoAssetPath});

  final String videoAssetPath;

  @override
  State<_HeroVideoBackground> createState() => _HeroVideoBackgroundState();
}

class _HeroVideoBackgroundState extends State<_HeroVideoBackground> {
  VideoPlayerController? _controller;
  Future<void>? _initializeFuture;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.asset(widget.videoAssetPath);
    _initializeFuture = _controller!.initialize().then((_) {
      if (!mounted) {
        return;
      }

      final controller = _controller;
      controller
        ?..setLooping(true)
        ..setVolume(0)
        ..play();
      setState(() {});
    }).catchError((_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _failed = true;
      });
    });
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed || _controller == null) {
      return DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF120B08), Color(0xFF070403)],
          ),
        ),
        child: SizedBox.expand(
          child: Image.asset(
            'assets/images/valcologo.png',
            fit: BoxFit.cover,
          ),
        ),
      );
    }

    return FutureBuilder<void>(
      future: _initializeFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done ||
            !_controller!.value.isInitialized) {
          return DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF120B08), Color(0xFF070403)],
              ),
            ),
            child: const SizedBox.expand(),
          );
        }

        return SizedBox.expand(
          child: FittedBox(
            fit: BoxFit.cover,
            clipBehavior: Clip.hardEdge,
            child: SizedBox(
              width: _controller!.value.size.width,
              height: _controller!.value.size.height,
              child: VideoPlayer(_controller!),
            ),
          ),
        );
      },
    );
  }
}
