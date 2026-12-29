import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class VideoThumbnailBox extends StatefulWidget {
  final String videoUrl;
  final BoxFit fit;
  final bool showPlayIcon;

  const VideoThumbnailBox({
    super.key,
    required this.videoUrl,
    this.fit = BoxFit.cover,
    this.showPlayIcon = true,
  });

  @override
  State<VideoThumbnailBox> createState() => _VideoThumbnailBoxState();
}

class _VideoThumbnailBoxState extends State<VideoThumbnailBox> {
  VideoPlayerController? _controller;
  bool _isReady = false;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _loadThumbnail();
  }

  @override
  void didUpdateWidget(covariant VideoThumbnailBox oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.videoUrl != widget.videoUrl) {
      _disposeController();
      _loadThumbnail();
    }
  }

  @override
  void dispose() {
    _disposeController();
    super.dispose();
  }

  void _disposeController() {
    _controller?.pause();
    _controller?.dispose();
    _controller = null;
  }

  Future<void> _loadThumbnail() async {
    setState(() {
      _isReady = false;
      _hasError = false;
    });

    try {
      final controller = VideoPlayerController.networkUrl(
        Uri.parse(widget.videoUrl),
      );

      _controller = controller;

      await controller.initialize();
      await controller.setVolume(0);
      await controller.pause();
      await controller.seekTo(Duration.zero);

      if (!mounted) return;

      setState(() {
        _isReady = true;
        _hasError = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _isReady = false;
        _hasError = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: Container(
        width: double.infinity,
        height: double.infinity,
        color: Colors.black,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SizedBox(
              width: constraints.maxWidth,
              height: constraints.maxHeight,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (_hasError)
                    const Center(
                      child: Icon(
                        Icons.videocam_off,
                        color: Colors.white70,
                        size: 36,
                      ),
                    )
                  else if (!_isReady || _controller == null)
                    const Center(
                      child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  else
                    Positioned.fill(
                      child: FittedBox(
                        fit: widget.fit,
                        clipBehavior: Clip.hardEdge,
                        child: SizedBox(
                          width: _controller!.value.size.width,
                          height: _controller!.value.size.height,
                          child: VideoPlayer(_controller!),
                        ),
                      ),
                    ),

                  if (widget.showPlayIcon)
                    const Center(
                      child: Icon(
                        Icons.play_circle_fill,
                        color: Colors.white,
                        size: 44,
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}