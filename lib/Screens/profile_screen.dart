import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../widgets/video_thumbnail_box.dart';
import '../services/api_service.dart';
import '../widgets/post_media_box.dart';
import '../widgets/user_avatar.dart';
import 'auth_screen.dart';
import 'create_post_screen.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatefulWidget {
  final String currentUserId;
  final Map<String, dynamic> userData;
  final ValueChanged<Map<String, dynamic>>? onCurrentUserChanged;
  final void Function(Map<String, dynamic> user)? onOpenProfile;
  final void Function(Map<String, dynamic> user)? onMessagePressed;

  const ProfileScreen({
    super.key,
    required this.userData,
    required this.currentUserId,
    this.onCurrentUserChanged,
    this.onOpenProfile,
    this.onMessagePressed,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ApiService _apiService = ApiService();

  late Map<String, dynamic> _userData;

  List<dynamic> _posts = [];

  bool _isFollowLoading = false;
  bool _isRefreshing = false;
  final bool _isPostsLoading = false;

  @override
  void initState() {
    super.initState();
    _userData = _normalizeUser(widget.userData);
    _posts = List<dynamic>.from(_userData['posts'] ?? []);
    _refreshProfile();
  }

  @override
  void didUpdateWidget(covariant ProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    final oldId = (
      oldWidget.userData['_id'] ??
      oldWidget.userData['id'] ??
      ''
    ).toString();

    final newId = (
      widget.userData['_id'] ??
      widget.userData['id'] ??
      ''
    ).toString();

    if (oldId != newId) {
      _userData = _normalizeUser(widget.userData);
      _posts = List<dynamic>.from(_userData['posts'] ?? []);
      _refreshProfile();
    }
  }

  Map<String, dynamic> _normalizeUser(Map<String, dynamic> user) {
    final id = (user['_id'] ?? user['id'] ?? '').toString();

    return {
      ...user,
      '_id': id,
      'id': id,
      'username': user['username'] ?? 'user',
      'email': user['email'] ?? '',
      'bio': user['bio'] ?? '',
      'profileImageUrl': user['profileImageUrl'] ?? '',
      'followers': user['followers'] ?? [],
      'following': user['following'] ?? [],
      'posts': user['posts'] ?? [],
    };
  }

  Map<String, dynamic> _mapFrom(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    return {};
  }

  String _fullMediaUrl(String mediaUrl) {
    return ApiService.fullMediaUrl(mediaUrl);
  }

  String _userIdFrom(dynamic user) {
    if (user is Map) {
      return (user['_id'] ?? user['id'] ?? '').toString();
    }

    return user.toString();
  }

  String _usernameFrom(dynamic user) {
    if (user is Map) {
      return (user['username'] ?? 'user').toString();
    }

    return user.toString();
  }

  String get _profileUserId {
    return (_userData['_id'] ?? _userData['id'] ?? '').toString();
  }

  bool get _isMe => widget.currentUserId == _profileUserId;

  List<dynamic> get _followers {
    return List<dynamic>.from(_userData['followers'] ?? []);
  }

  List<dynamic> get _following {
    return List<dynamic>.from(_userData['following'] ?? []);
  }

  bool get _isFollowing {
    return _followers.any((item) {
      final id = _userIdFrom(item);
      return id == widget.currentUserId;
    });
  }

  Future<void> _refreshProfile() async {
    if (_profileUserId.isEmpty) return;

    setState(() => _isRefreshing = true);

    final freshUser = await _apiService.getUserById(_profileUserId);
    final freshPosts = await _apiService.getUserPosts(_profileUserId);

    if (!mounted) return;

    setState(() {
      if (freshUser != null) {
        _userData = _normalizeUser(freshUser);
      }

      _posts = freshPosts;
      _isRefreshing = false;
    });

    if (_isMe && freshUser != null) {
      widget.onCurrentUserChanged?.call(_normalizeUser(freshUser));
    }
  }

  Future<void> _logout() async {
    await _apiService.logout();
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove('currentUserId');
    await prefs.remove('isLoggedIn');
    await prefs.remove('currentUsername');
    await prefs.remove('currentUserEmail');

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const AuthScreen()),
      (route) => false,
    );
  }

  Future<void> _toggleFollowAction() async {
    if (_isMe || _isFollowLoading) return;

    setState(() => _isFollowLoading = true);

    final response = await _apiService.toggleFollow(
      widget.currentUserId,
      _profileUserId,
    );

    if (!mounted) return;

    if (response['success'] == true && response['targetUser'] != null) {
      final targetUser = _normalizeUser(
        Map<String, dynamic>.from(response['targetUser']),
      );

      setState(() {
        _userData = targetUser;
        _isFollowLoading = false;
      });

      if (response['currentUser'] != null) {
        widget.onCurrentUserChanged?.call(
          _normalizeUser(
            Map<String, dynamic>.from(response['currentUser']),
          ),
        );
      }
    } else {
      setState(() => _isFollowLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(response['error'] ?? 'Follow action failed'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  Future<void> _openCreatePostScreen() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreatePostScreen(
          currentUserId: widget.currentUserId,
        ),
      ),
    );

    if (!mounted) return;

    if (result == true) {
      await _refreshProfile();
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Post uploaded successfully'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  void _updatePostInList(Map<String, dynamic> updatedPost) {
    final updatedPostId = (
      updatedPost['_id'] ??
      updatedPost['id'] ??
      ''
    ).toString();

    if (updatedPostId.isEmpty) return;

    setState(() {
      final index = _posts.indexWhere((post) {
        final postMap = _mapFrom(post);
        final postId = (
          postMap['_id'] ??
          postMap['id'] ??
          ''
        ).toString();

        return postId == updatedPostId;
      });

      if (index != -1) {
        _posts[index] = updatedPost;
      }
    });
  }

  Column _buildMetricColumn(
    String count,
    String label,
    Color primaryColor,
    Color secondaryColor,
  ) {
    return Column(
      children: [
        Text(
          count,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: primaryColor,
          ),
        ),
        Text(
          label,
          style: TextStyle(color: secondaryColor),
        ),
      ],
    );
  }

  void _showUsersList(String title, List<dynamic> users) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final primaryColor = isDark ? Colors.white : Colors.black;
        final secondaryColor = isDark ? Colors.white60 : Colors.black54;

        return Container(
          height: MediaQuery.of(context).size.height * 0.65,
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
                title,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: users.isEmpty
                    ? Center(
                        child: Text(
                          'No users found',
                          style: TextStyle(color: secondaryColor),
                        ),
                      )
                    : ListView.builder(
                        itemCount: users.length,
                        itemBuilder: (context, index) {
                          final user = _mapFrom(users[index]);

                          if (user.isEmpty) {
                            return ListTile(
                              leading: const CircleAvatar(
                                child: Icon(Icons.person),
                              ),
                              title: Text(
                                users[index].toString(),
                                style: TextStyle(color: primaryColor),
                              ),
                              subtitle: Text(
                                'Only user ID available. Backend must populate this user.',
                                style: TextStyle(color: secondaryColor),
                              ),
                            );
                          }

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
                            subtitle: Text(
                              (user['email'] ?? '').toString(),
                              style: TextStyle(color: secondaryColor),
                            ),
                            onTap: () {
                              Navigator.pop(context);
                              widget.onOpenProfile?.call(user);
                            },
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

  void _showPostPreview(Map<String, dynamic> post) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return ProfilePostPreviewSheet(
          currentUserId: widget.currentUserId,
          initialPost: post,
          onPostUpdated: _updatePostInList,
        );
      },
    );
  }

  Widget _buildPostGridItem(
  Map<String, dynamic> post,
  bool isDark,
  Color secondaryColor,
) {
  final mediaUrl = (post['mediaUrl'] ?? post['imageUrl'] ?? '').toString();
  final mediaType = (post['mediaType'] ?? 'image').toString();

  return AspectRatio(
    aspectRatio: 1,
    child: GestureDetector(
      onTap: () => _showPostPreview(post),
      child: ClipRect(
        child: Container(
          width: double.infinity,
          height: double.infinity,
          color: isDark ? Colors.grey[900] : Colors.grey[200],
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (mediaUrl.isNotEmpty && mediaType == 'video')
                VideoThumbnailBox(
                  videoUrl: _fullMediaUrl(mediaUrl),
                  fit: BoxFit.cover,
                  showPlayIcon: true,
                )
              else if (mediaUrl.isNotEmpty)
                Image.network(
                  _fullMediaUrl(mediaUrl),
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Icon(
                      Icons.broken_image,
                      color: secondaryColor,
                    );
                  },
                )
              else
                Center(
                  child: Icon(
                    mediaType == 'video'
                        ? Icons.play_circle_fill
                        : Icons.image,
                    color: secondaryColor,
                    size: 42,
                  ),
                ),

              if (mediaType == 'video')
                const Positioned(
                  top: 6,
                  right: 6,
                  child: Icon(
                    Icons.play_arrow,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = isDark ? Colors.white : Colors.black;
    final secondaryColor = isDark ? Colors.white60 : Colors.black54;

    final username = (_userData['username'] ?? 'user').toString();
    final bio = (_userData['bio'] ?? '').toString().trim();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          username,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: primaryColor,
          ),
        ),
        actions: [
          if (_isRefreshing)
            const Padding(
              padding: EdgeInsets.all(14),
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          if (_isMe)
            IconButton(
              icon: Icon(Icons.add_box_outlined, color: primaryColor),
              onPressed: _openCreatePostScreen,
            ),
          if (_isMe)
            IconButton(
              icon: const Icon(Icons.logout, color: Colors.redAccent),
              onPressed: _logout,
            ),
          IconButton(
            icon: Icon(Icons.menu, color: primaryColor),
            onPressed: () {},
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshProfile,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 10,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  UserAvatar(
                    user: _userData,
                    radius: 40,
                  ),
                  _buildMetricColumn(
                    _posts.length.toString(),
                    'Posts',
                    primaryColor,
                    secondaryColor,
                  ),
                  GestureDetector(
                    onTap: () => _showUsersList('Followers', _followers),
                    child: _buildMetricColumn(
                      _followers.length.toString(),
                      'Followers',
                      primaryColor,
                      secondaryColor,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => _showUsersList('Following', _following),
                    child: _buildMetricColumn(
                      _following.length.toString(),
                      'Following',
                      primaryColor,
                      secondaryColor,
                    ),
                  ),
                ],
              ),
            ),
            if (bio.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 4,
                ),
                child: Text(
                  bio,
                  style: TextStyle(color: primaryColor),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  if (_isMe) ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final updatedData = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => EditProfileScreen(
                                userData: _userData,
                                currentUserId: widget.currentUserId,
                              ),
                            ),
                          );

                          if (updatedData != null && mounted) {
                            final updatedUser = _normalizeUser(
                              Map<String, dynamic>.from(updatedData),
                            );

                            setState(() => _userData = updatedUser);
                            widget.onCurrentUserChanged?.call(updatedUser);
                          }
                        },
                        child: Text(
                          'Edit profile',
                          style: TextStyle(color: primaryColor),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _openCreatePostScreen,
                        child: Text(
                          'Add post',
                          style: TextStyle(color: primaryColor),
                        ),
                      ),
                    ),
                  ] else ...[
                    Expanded(
                      child: ElevatedButton(
                        onPressed:
                            _isFollowLoading ? null : _toggleFollowAction,
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              _isFollowing ? Colors.grey[300] : Colors.blue,
                          foregroundColor:
                              _isFollowing ? Colors.black : Colors.white,
                          elevation: 0,
                        ),
                        child: _isFollowLoading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(_isFollowing ? 'Unfollow' : 'Follow'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          widget.onMessagePressed?.call(_userData);
                        },
                        child: Text(
                          'Message',
                          style: TextStyle(color: primaryColor),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Divider(thickness: 0.5),
            Expanded(
              child: _isPostsLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _posts.isEmpty
                      ? ListView(
                          children: [
                            SizedBox(
                              height:
                                  MediaQuery.of(context).size.height * 0.45,
                              child: Center(
                                child: Text(
                                  _isMe
                                      ? 'No posts yet. Tap + to upload media.'
                                      : 'No posts yet.',
                                  style: TextStyle(color: secondaryColor),
                                ),
                              ),
                            ),
                          ],
                        )
                      : GridView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            crossAxisSpacing: 1,
                            mainAxisSpacing: 1,
                          ),
                          itemCount: _posts.length,
                          itemBuilder: (context, index) {
                            final post = _mapFrom(_posts[index]);

                            return _buildPostGridItem(
                              post,
                              isDark,
                              secondaryColor,
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class ProfilePostPreviewSheet extends StatefulWidget {
  final String currentUserId;
  final Map<String, dynamic> initialPost;
  final ValueChanged<Map<String, dynamic>> onPostUpdated;

  const ProfilePostPreviewSheet({
    super.key,
    required this.currentUserId,
    required this.initialPost,
    required this.onPostUpdated,
  });

  @override
  State<ProfilePostPreviewSheet> createState() =>
      _ProfilePostPreviewSheetState();
}

class _ProfilePostPreviewSheetState extends State<ProfilePostPreviewSheet> {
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
      return (user['username'] ?? 'user').toString();
    }

    return 'user';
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
        widget.onPostUpdated(freshPost);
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
      final updatedPost = Map<String, dynamic>.from(response['post']);

      setState(() {
        _post = updatedPost;
      });

      widget.onPostUpdated(updatedPost);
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
      final updatedPost = Map<String, dynamic>.from(response['post']);

      _commentController.clear();

      setState(() {
        _post = updatedPost;
      });

      widget.onPostUpdated(updatedPost);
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
      height: 430,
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

    return Container(
      height: MediaQuery.of(context).size.height * 0.92,
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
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
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              UserAvatar(
                                user: user,
                                radius: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  username,
                                  style: TextStyle(
                                    color: primaryColor,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              IconButton(
                                onPressed: () => Navigator.pop(context),
                                icon: Icon(Icons.close, color: primaryColor),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        children: [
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