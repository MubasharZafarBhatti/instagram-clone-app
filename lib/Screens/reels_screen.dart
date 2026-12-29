import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../widgets/post_video_player.dart';
import '../widgets/share_post_bottom_sheet.dart';
import '../widgets/user_avatar.dart';

class ReelsScreen extends StatefulWidget {
  final String currentUserId;

  const ReelsScreen({
    super.key,
    required this.currentUserId,
  });

  @override
  State<ReelsScreen> createState() => _ReelsScreenState();
}

class _ReelsScreenState extends State<ReelsScreen> {
  final ApiService _apiService = ApiService();

  List<dynamic> _reels = [];
  bool _isLoading = true;
  bool _isActionLoading = false;

  @override
  void initState() {
    super.initState();
    _loadReels();
  }

  Map<String, dynamic> _mapFrom(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    return {};
  }

  String _idFrom(dynamic item) {
    if (item is Map) {
      return (item['_id'] ?? item['id'] ?? '').toString();
    }

    return item.toString();
  }

  String _usernameFrom(dynamic item) {
    if (item is Map) {
      return (item['username'] ?? 'unknown_user').toString();
    }

    return item.toString();
  }

  String _fullMediaUrl(String mediaUrl) {
    return ApiService.fullMediaUrl(mediaUrl);
  }

  bool _isLikedByMe(Map<String, dynamic> reel) {
    final likes = List<dynamic>.from(reel['likes'] ?? []);

    return likes.any((like) {
      final likedUserId = _idFrom(like);
      return likedUserId == widget.currentUserId;
    });
  }

  Future<void> _loadReels() async {
    setState(() => _isLoading = true);

    final reels = await _apiService.getReels();

    if (!mounted) return;

    setState(() {
      _reels = reels;
      _isLoading = false;
    });
  }

  Future<void> _toggleLike(Map<String, dynamic> reel, int index) async {
    if (_isActionLoading) return;

    final postId = (reel['_id'] ?? reel['id'] ?? '').toString();

    if (postId.isEmpty) return;

    setState(() => _isActionLoading = true);

    final response = await _apiService.togglePostLike(
      postId: postId,
      userId: widget.currentUserId,
    );

    if (!mounted) return;

    setState(() => _isActionLoading = false);

    if (response['success'] == true && response['post'] != null) {
      setState(() {
        _reels[index] = response['post'];
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(response['error'] ?? 'Like action failed'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  Future<void> _addComment({
    required Map<String, dynamic> reel,
    required int index,
    required String text,
  }) async {
    final commentText = text.trim();
    final postId = (reel['_id'] ?? reel['id'] ?? '').toString();

    if (commentText.isEmpty || postId.isEmpty) return;

    final response = await _apiService.addComment(
      postId: postId,
      userId: widget.currentUserId,
      text: commentText,
    );

    if (!mounted) return;

    if (response['success'] == true && response['post'] != null) {
      setState(() {
        _reels[index] = response['post'];
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(response['error'] ?? 'Could not add comment'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  void _showLikesSheet(Map<String, dynamic> reel) {
    final likes = List<dynamic>.from(reel['likes'] ?? []);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.black,
      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.55,
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Container(
                width: 45,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Liked by',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: likes.isEmpty
                    ? const Center(
                        child: Text(
                          'No likes yet',
                          style: TextStyle(color: Colors.white60),
                        ),
                      )
                    : ListView.builder(
                        itemCount: likes.length,
                        itemBuilder: (context, index) {
                          final user = likes[index];

                          return ListTile(
                            leading: UserAvatar(
                              user: user,
                              radius: 24,
                              backgroundColor: Colors.white12,
                              iconColor: Colors.white70,
                            ),
                            title: Text(
                              _usernameFrom(user),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showCommentsSheet(Map<String, dynamic> reel, int reelIndex) {
    final commentController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.black,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final latestReel = _mapFrom(_reels[reelIndex]);
            final comments = List<dynamic>.from(latestReel['comments'] ?? []);

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Container(
                height: MediaQuery.of(context).size.height * 0.72,
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Container(
                      width: 45,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Comments',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: comments.isEmpty
                          ? const Center(
                              child: Text(
                                'No comments yet',
                                style: TextStyle(color: Colors.white60),
                              ),
                            )
                          : ListView.builder(
                              itemCount: comments.length,
                              itemBuilder: (context, index) {
                                final comment = _mapFrom(comments[index]);
                                final user = comment['user'];
                                final username = _usernameFrom(user);
                                final text = (comment['text'] ?? '').toString();

                                return ListTile(
                                  leading: UserAvatar(
                                    user: user,
                                    radius: 22,
                                    backgroundColor: Colors.white12,
                                    iconColor: Colors.white70,
                                  ),
                                  title: Text(
                                    username,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  subtitle: Text(
                                    text,
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                );
                              },
                            ),
                    ),
                    const Divider(color: Colors.white24),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: commentController,
                            style: const TextStyle(color: Colors.white),
                            decoration: InputDecoration(
                              hintText: 'Add a comment...',
                              hintStyle: const TextStyle(color: Colors.white60),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(24),
                                borderSide:
                                    const BorderSide(color: Colors.white24),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(24),
                                borderSide:
                                    const BorderSide(color: Colors.white70),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                            ),
                            onSubmitted: (_) async {
                              final text = commentController.text.trim();

                              if (text.isEmpty) return;

                              await _addComment(
                                reel: latestReel,
                                index: reelIndex,
                                text: text,
                              );

                              commentController.clear();

                              if (mounted) {
                                setModalState(() {});
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.send, color: Colors.blue),
                          onPressed: () async {
                            final text = commentController.text.trim();

                            if (text.isEmpty) return;

                            await _addComment(
                              reel: latestReel,
                              index: reelIndex,
                              text: text,
                            );

                            commentController.clear();

                            if (mounted) {
                              setModalState(() {});
                            }
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      commentController.dispose();
    });
  }

  void _showShareReelSheet(Map<String, dynamic> reel) {
    final postId = (reel['_id'] ?? reel['id'] ?? '').toString();

    if (postId.isEmpty) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return SharePostBottomSheet(
          currentUserId: widget.currentUserId,
          postId: postId,
          successText: 'Reel sent',
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _reels.isEmpty
              ? RefreshIndicator(
                  onRefresh: _loadReels,
                  child: ListView(
                    children: [
                      SizedBox(
                        height: MediaQuery.of(context).size.height * 0.85,
                        child: const Center(
                          child: Text(
                            'No reels found.',
                            style: TextStyle(color: Colors.white60),
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : PageView.builder(
                  scrollDirection: Axis.vertical,
                  itemCount: _reels.length,
                  itemBuilder: (context, index) {
                    final reel = _mapFrom(_reels[index]);
                    final likes = List<dynamic>.from(reel['likes'] ?? []);
                    final comments = List<dynamic>.from(reel['comments'] ?? []);

                    return ReelVideoItem(
                      key: ValueKey(reel['_id'] ?? index),
                      reel: reel,
                      currentUserId: widget.currentUserId,
                      isLiked: _isLikedByMe(reel),
                      likesCount: likes.length,
                      commentsCount: comments.length,
                      fullMediaUrl: _fullMediaUrl,
                      mapFrom: _mapFrom,
                      usernameFrom: _usernameFrom,
                      onLike: () => _toggleLike(reel, index),
                      onShowLikes: () => _showLikesSheet(reel),
                      onShowComments: () => _showCommentsSheet(reel, index),
                      onShare: () => _showShareReelSheet(reel),
                    );
                  },
                ),
    );
  }
}

class ReelVideoItem extends StatelessWidget {
  final Map<String, dynamic> reel;
  final String currentUserId;
  final bool isLiked;
  final int likesCount;
  final int commentsCount;
  final String Function(String mediaUrl) fullMediaUrl;
  final Map<String, dynamic> Function(dynamic data) mapFrom;
  final String Function(dynamic user) usernameFrom;
  final VoidCallback onLike;
  final VoidCallback onShowLikes;
  final VoidCallback onShowComments;
  final VoidCallback onShare;

  const ReelVideoItem({
    super.key,
    required this.reel,
    required this.currentUserId,
    required this.isLiked,
    required this.likesCount,
    required this.commentsCount,
    required this.fullMediaUrl,
    required this.mapFrom,
    required this.usernameFrom,
    required this.onLike,
    required this.onShowLikes,
    required this.onShowComments,
    required this.onShare,
  });

  @override
  Widget build(BuildContext context) {
    final creator = mapFrom(reel['user']);
    final username = usernameFrom(creator);
    final caption = (reel['caption'] ?? '').toString();

    final mediaUrl = (reel['mediaUrl'] ?? reel['videoUrl'] ?? '').toString();

    final screenHeight = MediaQuery.of(context).size.height;
    final safeTop = MediaQuery.of(context).padding.top;
    final safeBottom = MediaQuery.of(context).padding.bottom;

    final videoHeight = screenHeight - safeTop - safeBottom;

    return Container(
      color: Colors.black,
      child: SafeArea(
        child: Stack(
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: Container(
                  width: double.infinity,
                  height: videoHeight,
                  color: Colors.black,
                  child: mediaUrl.isEmpty
                      ? const Center(
                          child: Text(
                            'Video not found',
                            style: TextStyle(color: Colors.white60),
                          ),
                        )
                      : PostVideoPlayer(
                          videoUrl: fullMediaUrl(mediaUrl),
                          height: videoHeight,
                          fit: BoxFit.contain,
                          autoPlayWhenVisible: true,
                          startMuted: true,
                          showPlayIconWhenPaused: false,
                          showMuteButton: true,
                          tapToTogglePlay: true,
                        ),
                ),
              ),
            ),

            Positioned(
              top: 14,
              left: 15,
              child: Text(
                'Reels',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.95),
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            Positioned(
              bottom: 24,
              left: 15,
              right: 95,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 500),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        UserAvatar(
                          user: creator,
                          radius: 17,
                          backgroundColor: Colors.white12,
                          iconColor: Colors.white70,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            username,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (caption.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        caption,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            Positioned(
              bottom: 45,
              right: 15,
              child: Column(
                children: [
                  IconButton(
                    onPressed: onLike,
                    icon: Icon(
                      isLiked ? Icons.favorite : Icons.favorite_border,
                      size: 38,
                      color: isLiked ? Colors.red : Colors.white,
                    ),
                  ),
                  GestureDetector(
                    onTap: onShowLikes,
                    child: Text(
                      likesCount.toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  IconButton(
                    onPressed: onShowComments,
                    icon: const Icon(
                      Icons.chat_bubble_outline,
                      size: 35,
                      color: Colors.white,
                    ),
                  ),
                  GestureDetector(
                    onTap: onShowComments,
                    child: Text(
                      commentsCount.toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  IconButton(
                    onPressed: onShare,
                    icon: const Icon(
                      Icons.send_outlined,
                      size: 34,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}