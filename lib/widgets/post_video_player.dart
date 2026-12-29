import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';
import 'package:visibility_detector/visibility_detector.dart';

class GlobalVideoAudioState {
  static const String _storageKey = 'global_video_muted';

  static final ValueNotifier<bool> isMuted = ValueNotifier<bool>(true);

  static bool _isLoaded = false;

  static Future<void> load({bool defaultMuted = true}) async {
    if (_isLoaded) return;

    final prefs = await SharedPreferences.getInstance();
    isMuted.value = prefs.getBool(_storageKey) ?? defaultMuted;
    _isLoaded = true;
  }

  static Future<void> setMuted(bool muted) async {
    isMuted.value = muted;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_storageKey, muted);
  }
}

class PostVideoPlayer extends StatefulWidget {
  final String videoUrl;
  final double height;
  final BoxFit fit;
  final double borderRadius;
  final bool autoPlayWhenVisible;
  final bool startMuted;
  final bool showPlayIconWhenPaused;
  final bool showMuteButton;
  final bool tapToTogglePlay;

  const PostVideoPlayer({
    super.key,
    required this.videoUrl,
    this.height = 430,
    this.fit = BoxFit.contain,
    this.borderRadius = 0,
    this.autoPlayWhenVisible = true,
    this.startMuted = true,
    this.showPlayIconWhenPaused = false,
    this.showMuteButton = true,
    this.tapToTogglePlay = false,
  });

  @override
  State<PostVideoPlayer> createState() => _PostVideoPlayerState();
}

class _PostVideoPlayerState extends State<PostVideoPlayer> {
  VideoPlayerController? _controller;

  bool _isReady = false;
  bool _hasError = false;
  bool _isPlaying = false;
  bool _isMuted = true;
  bool _manuallyPaused = false;

  @override
  void initState() {
    super.initState();

    _isMuted = GlobalVideoAudioState.isMuted.value;
    GlobalVideoAudioState.isMuted.addListener(_onGlobalMuteChanged);

    _loadMuteStateAndInitialize();
  }

  @override
  void didUpdateWidget(covariant PostVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.videoUrl != widget.videoUrl) {
      _disposeController();

      setState(() {
        _isReady = false;
        _hasError = false;
        _isPlaying = false;
        _manuallyPaused = false;
        _isMuted = GlobalVideoAudioState.isMuted.value;
      });

      _initializeVideo();
    }
  }

  @override
  void dispose() {
    GlobalVideoAudioState.isMuted.removeListener(_onGlobalMuteChanged);
    _disposeController();
    super.dispose();
  }

  Future<void> _loadMuteStateAndInitialize() async {
    await GlobalVideoAudioState.load(defaultMuted: widget.startMuted);

    if (!mounted) return;

    setState(() {
      _isMuted = GlobalVideoAudioState.isMuted.value;
    });

    await _initializeVideo();
  }

  void _disposeController() {
    _controller?.removeListener(_videoListener);
    _controller?.pause();
    _controller?.dispose();
    _controller = null;
  }

  void _videoListener() {
    final controller = _controller;

    if (controller == null || !mounted) return;

    final playingNow = controller.value.isPlaying;

    if (playingNow != _isPlaying) {
      setState(() {
        _isPlaying = playingNow;
      });
    }
  }

  void _onGlobalMuteChanged() {
    final muted = GlobalVideoAudioState.isMuted.value;
    final controller = _controller;

    if (mounted) {
      setState(() {
        _isMuted = muted;
      });
    }

    if (controller != null && controller.value.isInitialized) {
      controller.setVolume(muted ? 0 : 1);
    }
  }

  Future<void> _initializeVideo() async {
    try {
      final controller = VideoPlayerController.networkUrl(
        Uri.parse(widget.videoUrl),
      );

      _controller = controller;

      await controller.initialize();

      if (!mounted) return;

      _isMuted = GlobalVideoAudioState.isMuted.value;

      controller
        ..setLooping(true)
        ..setVolume(_isMuted ? 0 : 1)
        ..addListener(_videoListener);

      setState(() {
        _isReady = true;
        _hasError = false;
      });

      if (!widget.autoPlayWhenVisible) {
        await _safePlay();
      }
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _isReady = false;
        _hasError = true;
      });
    }
  }

  Future<void> _safePlay() async {
    final controller = _controller;

    if (controller == null || !controller.value.isInitialized) return;

    try {
      await controller.play();
    } catch (_) {
      await controller.setVolume(0);
      await GlobalVideoAudioState.setMuted(true);

      try {
        await controller.play();
      } catch (_) {
        // Browser may block autoplay with sound.
      }
    }
  }

  void _handleVisibility(double visibleFraction) {
    if (!widget.autoPlayWhenVisible) return;

    final controller = _controller;

    if (controller == null || !controller.value.isInitialized) return;

    if (visibleFraction > 0.65 && !_manuallyPaused) {
      _safePlay();
    } else if (visibleFraction < 0.25) {
      controller.pause();
    }
  }

  Future<void> _togglePlayPause() async {
    if (!widget.tapToTogglePlay) return;

    final controller = _controller;

    if (controller == null || !controller.value.isInitialized) return;

    if (controller.value.isPlaying) {
      _manuallyPaused = true;
      await controller.pause();
    } else {
      _manuallyPaused = false;
      await _safePlay();
    }

    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _toggleMute() async {
    final newMutedValue = !GlobalVideoAudioState.isMuted.value;

    await GlobalVideoAudioState.setMuted(newMutedValue);

    final controller = _controller;

    if (controller != null && controller.value.isInitialized) {
      await controller.setVolume(newMutedValue ? 0 : 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    return VisibilityDetector(
      key: ValueKey('video-${widget.videoUrl}'),
      onVisibilityChanged: (info) {
        _handleVisibility(info.visibleFraction);
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.borderRadius),
        child: Container(
          height: widget.height,
          width: double.infinity,
          color: Colors.black,
          child: _hasError
              ? const Center(
                  child: Text(
                    'Video could not load',
                    style: TextStyle(color: Colors.white60),
                  ),
                )
              : !_isReady || _controller == null
                  ? const Center(child: CircularProgressIndicator())
                  : Stack(
                      alignment: Alignment.center,
                      children: [
                        GestureDetector(
                          onTap: widget.tapToTogglePlay
                              ? _togglePlayPause
                              : null,
                          child: SizedBox.expand(
                            child: FittedBox(
                              fit: widget.fit,
                              child: SizedBox(
                                width: _controller!.value.size.width,
                                height: _controller!.value.size.height,
                                child: VideoPlayer(_controller!),
                              ),
                            ),
                          ),
                        ),

                        if (widget.showPlayIconWhenPaused && !_isPlaying)
                          IgnorePointer(
                            child: Container(
                              width: 76,
                              height: 76,
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.28),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.play_arrow,
                                color: Colors.white,
                                size: 54,
                              ),
                            ),
                          ),

                        if (widget.showMuteButton)
                          Positioned(
                            right: 12,
                            bottom: 12,
                            child: GestureDetector(
                              onTap: _toggleMute,
                              child: Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.55),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  _isMuted
                                      ? Icons.volume_off
                                      : Icons.volume_up,
                                  color: Colors.white,
                                  size: 21,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
        ),
      ),
    );
  }
}