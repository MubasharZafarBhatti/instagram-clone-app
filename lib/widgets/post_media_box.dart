import 'package:flutter/material.dart';

import '../services/api_service.dart';
import 'post_video_player.dart';

class PostMediaBox extends StatelessWidget {
  final String mediaUrl;
  final String mediaType;

  final double height;
  final double borderRadius;

  final BoxFit imageFit;
  final BoxFit videoFit;

  final bool autoPlayVideo;
  final bool startVideoMuted;
  final bool showVideoPlayIcon;
  final bool showVideoMuteButton;

  const PostMediaBox({
    super.key,
    required this.mediaUrl,
    required this.mediaType,
    this.height = 430,
    this.borderRadius = 0,
    this.imageFit = BoxFit.contain,
    this.videoFit = BoxFit.contain,
    this.autoPlayVideo = true,
    this.startVideoMuted = true,
    this.showVideoPlayIcon = false,
    this.showVideoMuteButton = true,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (mediaUrl.isEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Container(
          height: height,
          width: double.infinity,
          color: isDark ? Colors.grey[900] : Colors.grey[200],
          child: Icon(
            Icons.image,
            size: 60,
            color: isDark ? Colors.white12 : Colors.black12,
          ),
        ),
      );
    }

    final fullUrl = ApiService.fullMediaUrl(mediaUrl);

    if (mediaType == 'video') {
      return PostVideoPlayer(
        videoUrl: fullUrl,
        height: height,
        fit: videoFit,
        borderRadius: borderRadius,
        autoPlayWhenVisible: autoPlayVideo,
        startMuted: startVideoMuted,
        showPlayIconWhenPaused: showVideoPlayIcon,
        showMuteButton: showVideoMuteButton,
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        height: height,
        width: double.infinity,
        color: isDark ? Colors.black : Colors.grey[100],
        child: Image.network(
          fullUrl,
          fit: imageFit,
          errorBuilder: (context, error, stackTrace) {
            return Icon(
              Icons.broken_image,
              size: 60,
              color: isDark ? Colors.white12 : Colors.black12,
            );
          },
        ),
      ),
    );
  }
}