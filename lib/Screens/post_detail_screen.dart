import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../widgets/post_media_box.dart';
import '../widgets/user_avatar.dart';

class PostDetailScreen extends StatefulWidget {
  final String currentUserId;
  final Map<String, dynamic> initialPost;

  const PostDetailScreen({
    super.key,
    required this.currentUserId,
    required this.initialPost,
  });

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  final ApiService _apiService = ApiService();
  final TextEditingController _commentController = TextEditingController();

  late Map<String, dynamic> _post;

  bool _isLoading = false;
  bool _isActionLoading = false;

  @override
  void initState() {
    super.initState();
    _post = Map<String, dynamic>.from(widget.initialPost);
    _loadFreshPost();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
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

  String _usernameFrom(dynamic user) {
    if (user is Map) {
      return (user['username'] ?? 'unknown_user').toString();
    }

    return 'unknown_user';
  }

  bool _isLikedByMe() {
    final likes = List<dynamic>.from(_post['likes'] ?? []);

    return likes.any((like) {
      final likedUserId = _idFrom(like);
      return likedUserId == widget.currentUserId;
    });
  }

  Future<void> _loadFreshPost() async {
    final postId = (_post['_id'] ?? _post['id'] ?? '').toString();

    if (postId.isEmpty) return;

    setState(() => _isLoading = true);

    final freshPost = await _apiService.getPostById(postId);

    if (!mounted) return;

    setState(() {
      if (freshPost != null) {
        _post = freshPost;
      }

      _isLoading = false;
    });
  }

  Future<void> _toggleLike() async {
    if (_isActionLoading) return;

    final postId = (_post['_id'] ?? _post['id'] ?? '').toString();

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
        _post = Map<String, dynamic>.from(response['post']);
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

  Future<void> _addComment() async {
    final text = _commentController.text.trim();
    final postId = (_post['_id'] ?? _post['id'] ?? '').toString();

    if (text.isEmpty || postId.isEmpty) return;

    final response = await _apiService.addComment(
      postId: postId,
      userId: widget.currentUserId,
      text: text,
    );

    if (!mounted) return;

    if (response['success'] == true && response['post'] != null) {
      _commentController.clear();

      setState(() {
        _post = Map<String, dynamic>.from(response['post']);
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

  void _showLikesSheet() {
    final likes = List<dynamic>.from(_post['likes'] ?? []);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final primaryColor = isDark ? Colors.white : Colors.black;
        final secondaryColor = isDark ? Colors.white60 : Colors.black54;

        return Container(
          height: MediaQuery.of(context).size.height * 0.55,
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Container(
                width: 45,
                height: 5,
                decoration: BoxDecoration(
                  color: secondaryColor.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Liked by',
                style: TextStyle(
                  color: primaryColor,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: likes.isEmpty
                    ? Center(
                        child: Text(
                          'No likes yet',
                          style: TextStyle(color: secondaryColor),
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
                            ),
                            title: Text(
                              _usernameFrom(user),
                              style: TextStyle(
                                color: primaryColor,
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

  Widget _buildMedia() {
    final mediaUrl = (_post['mediaUrl'] ?? '').toString();
    final mediaType = (_post['mediaType'] ?? 'image').toString();

    return PostMediaBox(
      mediaUrl: mediaUrl,
      mediaType: mediaType,
      height: 460,
      imageFit: BoxFit.contain,
      videoFit: BoxFit.contain,
      autoPlayVideo: false,
      showVideoPlayIcon: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = isDark ? Colors.white : Colors.black;
    final secondaryColor = isDark ? Colors.white60 : Colors.black54;

    final user = _mapFrom(_post['user']);
    final username = _usernameFrom(user);
    final caption = (_post['caption'] ?? '').toString();

    final likes = List<dynamic>.from(_post['likes'] ?? []);
    final comments = List<dynamic>.from(_post['comments'] ?? []);
    final isLiked = _isLikedByMe();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Post'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: Column(
                  children: [
                    Expanded(
                      child: ListView(
                        children: [
                          ListTile(
                            leading: UserAvatar(
                              user: user,
                              radius: 22,
                            ),
                            title: Text(
                              username,
                              style: TextStyle(
                                color: primaryColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          _buildMedia(),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 6,
                            ),
                            child: Row(
                              children: [
                                IconButton(
                                  onPressed:
                                      _isActionLoading ? null : _toggleLike,
                                  icon: Icon(
                                    isLiked
                                        ? Icons.favorite
                                        : Icons.favorite_border,
                                    color: isLiked ? Colors.red : primaryColor,
                                    size: 28,
                                  ),
                                ),
                                Icon(
                                  Icons.chat_bubble_outline,
                                  color: primaryColor,
                                ),
                              ],
                            ),
                          ),
                          GestureDetector(
                            onTap: _showLikesSheet,
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                              child: Text(
                                likes.isEmpty
                                    ? 'No likes yet'
                                    : isLiked
                                        ? 'Liked by you${likes.length > 1 ? ' and ${likes.length - 1} others' : ''}'
                                        : '${likes.length} ${likes.length == 1 ? 'like' : 'likes'}',
                                style: TextStyle(
                                  color: primaryColor,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                          if (caption.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              child: RichText(
                                text: TextSpan(
                                  children: [
                                    TextSpan(
                                      text: '$username ',
                                      style: TextStyle(
                                        color: primaryColor,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    TextSpan(
                                      text: caption,
                                      style: TextStyle(color: primaryColor),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          const Divider(),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              'Comments',
                              style: TextStyle(
                                color: primaryColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          if (comments.isEmpty)
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                              child: Text(
                                'No comments yet',
                                style: TextStyle(color: secondaryColor),
                              ),
                            )
                          else
                            ...comments.map((commentData) {
                              final comment = _mapFrom(commentData);
                              final commentUser = comment['user'];
                              final commentText =
                                  (comment['text'] ?? '').toString();

                              return ListTile(
                                leading: UserAvatar(
                                  user: commentUser,
                                  radius: 18,
                                ),
                                title: Text(
                                  _usernameFrom(commentUser),
                                  style: TextStyle(
                                    color: primaryColor,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                subtitle: Text(
                                  commentText,
                                  style: TextStyle(color: primaryColor),
                                ),
                              );
                            }),
                        ],
                      ),
                    ),
                    SafeArea(
                      top: false,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          border: Border(
                            top: BorderSide(
                              color: isDark ? Colors.white12 : Colors.black12,
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _commentController,
                                style: TextStyle(color: primaryColor),
                                decoration: InputDecoration(
                                  hintText: 'Add a comment...',
                                  hintStyle:
                                      TextStyle(color: secondaryColor),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(24),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 10,
                                  ),
                                ),
                                onSubmitted: (_) => _addComment(),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              onPressed: _addComment,
                              icon: const Icon(Icons.send, color: Colors.blue),
                            ),
                          ],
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