import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/api_service.dart';
import '../widgets/post_media_box.dart';
import '../widgets/post_video_player.dart';
import '../widgets/share_post_bottom_sheet.dart';
import '../widgets/user_avatar.dart';

class HomeScreen extends StatefulWidget {
  final String currentUserId;

  const HomeScreen({
    super.key,
    required this.currentUserId,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ApiService _apiService = ApiService();
  final ImagePicker _imagePicker = ImagePicker();

  List<dynamic> _posts = [];
  List<dynamic> _storyGroups = [];

  bool _isLoading = true;
  bool _isActionLoading = false;
  bool _isUploadingStory = false;

  @override
  void initState() {
    super.initState();
    _loadHomeData();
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

  dynamic _currentUserForStoryAvatar() {
    for (final group in _storyGroups) {
      final groupMap = _mapFrom(group);
      final user = _mapFrom(groupMap['user']);
      final userId = _idFrom(user);

      if (userId == widget.currentUserId) {
        return user;
      }
    }

    return const {};
  }

  bool _isLikedByMe(Map<String, dynamic> post) {
    final likes = List<dynamic>.from(post['likes'] ?? []);

    return likes.any((like) {
      final likedUserId = _idFrom(like);
      return likedUserId == widget.currentUserId;
    });
  }

  bool _isMyStoryGroup(Map<String, dynamic> storyGroup) {
    final user = _mapFrom(storyGroup['user']);
    final userId = _idFrom(user);
    return userId == widget.currentUserId;
  }

  Future<void> _loadHomeData() async {
    setState(() => _isLoading = true);

    final postsFuture = _apiService.getHomeFeed();
    final storiesFuture = _apiService.getStoriesFeed(widget.currentUserId);

    final posts = await postsFuture;
    final stories = await storiesFuture;

    if (!mounted) return;

    setState(() {
      _posts = posts;
      _storyGroups = stories;
      _isLoading = false;
    });
  }

  Future<void> _toggleLike(Map<String, dynamic> post, int index) async {
    if (_isActionLoading) return;

    final postId = (post['_id'] ?? post['id'] ?? '').toString();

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
        _posts[index] = response['post'];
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
    required Map<String, dynamic> post,
    required int index,
    required String text,
  }) async {
    final commentText = text.trim();
    final postId = (post['_id'] ?? post['id'] ?? '').toString();

    if (commentText.isEmpty || postId.isEmpty) return;

    final response = await _apiService.addComment(
      postId: postId,
      userId: widget.currentUserId,
      text: commentText,
    );

    if (!mounted) return;

    if (response['success'] == true && response['post'] != null) {
      setState(() {
        _posts[index] = response['post'];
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

  Future<void> _pickAndUploadStory(String mediaType) async {
    XFile? pickedFile;

    if (mediaType == 'image') {
      pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
    } else {
      pickedFile = await _imagePicker.pickVideo(
        source: ImageSource.gallery,
      );
    }

    if (pickedFile == null) return;

    if (!mounted) return;

    setState(() => _isUploadingStory = true);

    final response = await _apiService.uploadStory(
      userId: widget.currentUserId,
      mediaFile: pickedFile,
      mediaType: mediaType,
    );

    if (!mounted) return;

    setState(() => _isUploadingStory = false);

    if (response['success'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Story uploaded successfully'),
          backgroundColor: Colors.green,
        ),
      );

      await _loadHomeData();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(response['error'] ?? 'Story upload failed'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  void _showAddStorySheet() {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final primaryColor = isDark ? Colors.white : Colors.black;
        final secondaryColor = isDark ? Colors.white60 : Colors.black54;

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Wrap(
              children: [
                Center(
                  child: Container(
                    width: 45,
                    height: 5,
                    decoration: BoxDecoration(
                      color: secondaryColor.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                ListTile(
                  leading: Icon(Icons.image_outlined, color: primaryColor),
                  title: Text(
                    'Add image story',
                    style: TextStyle(color: primaryColor),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _pickAndUploadStory('image');
                  },
                ),
                ListTile(
                  leading: Icon(
                    Icons.video_library_outlined,
                    color: primaryColor,
                  ),
                  title: Text(
                    'Add video story',
                    style: TextStyle(color: primaryColor),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _pickAndUploadStory('video');
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _openStoryViewer(Map<String, dynamic> storyGroup) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => StoryViewerScreen(
          storyGroup: storyGroup,
          currentUserId: widget.currentUserId,
          onStoryChanged: _loadHomeData,
        ),
      ),
    );
  }

  Future<void> _showSharePostSheet(Map<String, dynamic> post) async {
    final postId = (post['_id'] ?? post['id'] ?? '').toString();

    if (postId.isEmpty) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return SharePostBottomSheet(
          currentUserId: widget.currentUserId,
          postId: postId,
          successText: 'Post sent',
        );
      },
    );
  }

  void _showLikesSheet(Map<String, dynamic> post) {
    final likes = List<dynamic>.from(post['likes'] ?? []);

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

  void _showCommentsSheet(Map<String, dynamic> post, int postIndex) {
    final commentController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final primaryColor = isDark ? Colors.white : Colors.black;
        final secondaryColor = isDark ? Colors.white60 : Colors.black54;

        return StatefulBuilder(
          builder: (context, setModalState) {
            final latestPost = _mapFrom(_posts[postIndex]);
            final comments = List<dynamic>.from(latestPost['comments'] ?? []);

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
                        color: secondaryColor.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Comments',
                      style: TextStyle(
                        color: primaryColor,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: comments.isEmpty
                          ? Center(
                              child: Text(
                                'No comments yet',
                                style: TextStyle(color: secondaryColor),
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
                                  ),
                                  title: Text(
                                    username,
                                    style: TextStyle(
                                      color: primaryColor,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  subtitle: Text(
                                    text,
                                    style: TextStyle(color: primaryColor),
                                  ),
                                );
                              },
                            ),
                    ),
                    const Divider(),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: commentController,
                            style: TextStyle(color: primaryColor),
                            decoration: InputDecoration(
                              hintText: 'Add a comment...',
                              hintStyle: TextStyle(color: secondaryColor),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(24),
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
                                post: latestPost,
                                index: postIndex,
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
                              post: latestPost,
                              index: postIndex,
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

  Widget _buildStoriesRow(
    bool isDark,
    Color primaryColor,
    Color secondaryColor,
  ) {
    return Container(
      width: double.infinity,
      height: 116,
      padding: const EdgeInsets.only(
        left: 12,
        right: 12,
        top: 8,
        bottom: 8,
      ),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: isDark ? Colors.white12 : Colors.black12,
          ),
        ),
      ),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _storyGroups.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            return Padding(
              padding: const EdgeInsets.only(right: 14),
              child: GestureDetector(
                onTap: _isUploadingStory ? null : _showAddStorySheet,
                child: Column(
                  children: [
                    Stack(
                      children: [
                        UserAvatar(
                          user: _currentUserForStoryAvatar(),
                          radius: 32,
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: CircleAvatar(
                            radius: 11,
                            backgroundColor: Colors.blue,
                            child: _isUploadingStory
                                ? const SizedBox(
                                    width: 10,
                                    height: 10,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(
                                    Icons.add,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Your story',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: primaryColor,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          final storyGroup = _mapFrom(_storyGroups[index - 1]);
          final user = _mapFrom(storyGroup['user']);
          final username = _usernameFrom(user);
          final stories = List<dynamic>.from(storyGroup['stories'] ?? []);

          return Padding(
            padding: const EdgeInsets.only(right: 14),
            child: GestureDetector(
              onTap: stories.isEmpty ? null : () => _openStoryViewer(storyGroup),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _isMyStoryGroup(storyGroup)
                            ? Colors.blue
                            : Colors.pinkAccent,
                        width: 2,
                      ),
                    ),
                    child: UserAvatar(
                      user: user,
                      radius: 30,
                    ),
                  ),
                  const SizedBox(height: 5),
                  SizedBox(
                    width: 68,
                    child: Text(
                      username,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: primaryColor,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMedia(Map<String, dynamic> post) {
    final mediaUrl = (post['mediaUrl'] ?? post['imageUrl'] ?? '').toString();
    final mediaType = (post['mediaType'] ?? 'image').toString();

    return PostMediaBox(
      mediaUrl: mediaUrl,
      mediaType: mediaType,
      height: 520,
      imageFit: BoxFit.contain,
      videoFit: BoxFit.contain,
      autoPlayVideo: true,
      startVideoMuted: true,
      showVideoPlayIcon: false,
      showVideoMuteButton: true,
    );
  }

  Widget _buildPostCard(
    Map<String, dynamic> post,
    int index,
    Color primaryColor,
    Color secondaryColor,
    bool isDark,
  ) {
    final user = _mapFrom(post['user']);
    final username = user['username'] ?? 'unknown_user';
    final caption = (post['caption'] ?? '').toString();
    final likes = List<dynamic>.from(post['likes'] ?? []);
    final comments = List<dynamic>.from(post['comments'] ?? []);
    final isLiked = _isLikedByMe(post);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            color: isDark ? Colors.black : Colors.white,
            border: Border(
              bottom: BorderSide(
                color: isDark ? Colors.white12 : Colors.black12,
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                leading: UserAvatar(
                  user: user,
                  radius: 22,
                ),
                title: Text(
                  username,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: primaryColor,
                  ),
                ),
                trailing: Icon(Icons.more_horiz, color: primaryColor),
              ),
              _buildMedia(post),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8.0,
                  vertical: 6,
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => _toggleLike(post, index),
                      icon: Icon(
                        isLiked ? Icons.favorite : Icons.favorite_border,
                        color: isLiked ? Colors.red : primaryColor,
                        size: 28,
                      ),
                    ),
                    IconButton(
                      onPressed: () => _showCommentsSheet(post, index),
                      icon: Icon(
                        Icons.chat_bubble_outline,
                        color: primaryColor,
                        size: 26,
                      ),
                    ),
                    IconButton(
                      onPressed: () => _showSharePostSheet(post),
                      icon: Icon(
                        Icons.send_outlined,
                        color: primaryColor,
                        size: 26,
                      ),
                    ),
                  ],
                ),
              ),
              if (likes.isNotEmpty)
                GestureDetector(
                  onTap: () => _showLikesSheet(post),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      '${likes.length} ${likes.length == 1 ? 'like' : 'likes'}',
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
                    vertical: 4,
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
              GestureDetector(
                onTap: () => _showCommentsSheet(post, index),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  child: Text(
                    comments.isEmpty
                        ? 'Add a comment'
                        : 'View all ${comments.length} comments',
                    style: TextStyle(color: secondaryColor),
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeed(Color primaryColor, Color secondaryColor, bool isDark) {
    if (_posts.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadHomeData,
        child: ListView(
          children: [
            _buildStoriesRow(isDark, primaryColor, secondaryColor),
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.55,
              child: Center(
                child: Text(
                  'No posts available yet.',
                  style: TextStyle(color: secondaryColor),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadHomeData,
      child: ListView.builder(
        itemCount: _posts.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            return _buildStoriesRow(isDark, primaryColor, secondaryColor);
          }

          final postIndex = index - 1;
          final post = _mapFrom(_posts[postIndex]);

          return _buildPostCard(
            post,
            postIndex,
            primaryColor,
            secondaryColor,
            isDark,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = isDark ? Colors.white : Colors.black;
    final secondaryColor = isDark ? Colors.white60 : Colors.black54;

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          'Instagram',
          style: TextStyle(
            fontFamily: 'Billabong',
            fontSize: 30,
            color: primaryColor,
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildFeed(primaryColor, secondaryColor, isDark),
    );
  }
}

class StoryViewerScreen extends StatefulWidget {
  final Map<String, dynamic> storyGroup;
  final String currentUserId;
  final VoidCallback onStoryChanged;

  const StoryViewerScreen({
    super.key,
    required this.storyGroup,
    required this.currentUserId,
    required this.onStoryChanged,
  });

  @override
  State<StoryViewerScreen> createState() => _StoryViewerScreenState();
}

class _StoryViewerScreenState extends State<StoryViewerScreen> {
  final ApiService _apiService = ApiService();
  final PageController _pageController = PageController();

  late Map<String, dynamic> _storyGroup;
  late List<dynamic> _stories;

  int _currentIndex = 0;
  final Set<String> _viewedStoryIds = {};

  @override
  void initState() {
    super.initState();

    _storyGroup = Map<String, dynamic>.from(widget.storyGroup);
    _stories = List<dynamic>.from(_storyGroup['stories'] ?? []);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _markCurrentStoryViewed();
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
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

  String _fullMediaUrl(String mediaUrl) {
    return ApiService.fullMediaUrl(mediaUrl);
  }

  bool get _isOwner {
    final user = _mapFrom(_storyGroup['user']);
    final ownerId = _idFrom(user);
    return ownerId == widget.currentUserId;
  }

  Future<void> _markCurrentStoryViewed() async {
    if (_stories.isEmpty) return;

    final story = _mapFrom(_stories[_currentIndex]);
    final storyId = _idFrom(story);

    if (storyId.isEmpty || _viewedStoryIds.contains(storyId)) return;

    _viewedStoryIds.add(storyId);

    final response = await _apiService.markStoryViewed(
      storyId: storyId,
      userId: widget.currentUserId,
    );

    if (!mounted) return;

    if (response['success'] == true && response['story'] != null) {
      setState(() {
        _stories[_currentIndex] = response['story'];
      });
    }
  }

  Future<void> _deleteCurrentStory() async {
    if (_stories.isEmpty) return;

    final story = _mapFrom(_stories[_currentIndex]);
    final storyId = _idFrom(story);

    if (storyId.isEmpty) return;

    final response = await _apiService.deleteStory(
      storyId: storyId,
      userId: widget.currentUserId,
    );

    if (!mounted) return;

    if (response['success'] == true) {
      setState(() {
        _stories.removeAt(_currentIndex);

        if (_currentIndex >= _stories.length) {
          _currentIndex = _stories.length - 1;
        }
      });

      widget.onStoryChanged();

      if (_stories.isEmpty) {
        Navigator.pop(context);
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(response['error'] ?? 'Could not delete story'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  void _showViewersSheet() {
    if (_stories.isEmpty) return;

    final story = _mapFrom(_stories[_currentIndex]);
    final viewers = List<dynamic>.from(story['viewers'] ?? []);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.black,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.6,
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
                'Story viewers',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: viewers.isEmpty
                    ? const Center(
                        child: Text(
                          'No views yet',
                          style: TextStyle(color: Colors.white60),
                        ),
                      )
                    : ListView.builder(
                        itemCount: viewers.length,
                        itemBuilder: (context, index) {
                          final viewer = _mapFrom(viewers[index]);
                          final user = _mapFrom(viewer['user']);

                          return ListTile(
                            leading: UserAvatar(
                              user: user,
                              radius: 22,
                              backgroundColor: Colors.white12,
                              iconColor: Colors.white70,
                            ),
                            title: Text(
                              user['username'] ?? 'user',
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

  void _goNext() {
    if (_currentIndex < _stories.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    } else {
      Navigator.pop(context);
    }
  }

  void _goPrevious() {
    if (_currentIndex > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _mapFrom(_storyGroup['user']);
    final username = user['username'] ?? 'user';

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: _stories.isEmpty
            ? const Center(
                child: Text(
                  'No story found',
                  style: TextStyle(color: Colors.white60),
                ),
              )
            : Stack(
                children: [
                  PageView.builder(
                    controller: _pageController,
                    itemCount: _stories.length,
                    onPageChanged: (index) {
                      setState(() => _currentIndex = index);
                      _markCurrentStoryViewed();
                    },
                    itemBuilder: (context, index) {
                      final story = _mapFrom(_stories[index]);
                      final mediaUrl = (story['mediaUrl'] ?? '').toString();
                      final mediaType =
                          (story['mediaType'] ?? 'image').toString();

                      if (mediaType == 'video') {
                        return PostVideoPlayer(
                          videoUrl: _fullMediaUrl(mediaUrl),
                          height: MediaQuery.of(context).size.height,
                          fit: BoxFit.contain,
                          autoPlayWhenVisible: false,
                          startMuted: true,
                          showPlayIconWhenPaused: true,
                          showMuteButton: true,
                        );
                      }

                      return GestureDetector(
                        onTapUp: (details) {
                          final width = MediaQuery.of(context).size.width;

                          if (details.localPosition.dx < width * 0.35) {
                            _goPrevious();
                          } else {
                            _goNext();
                          }
                        },
                        child: Center(
                          child: Image.network(
                            _fullMediaUrl(mediaUrl),
                            fit: BoxFit.contain,
                            width: double.infinity,
                            errorBuilder: (context, error, stackTrace) {
                              return const Text(
                                'Story image could not load',
                                style: TextStyle(color: Colors.white60),
                              );
                            },
                          ),
                        ),
                      );
                    },
                  ),
                  Positioned(
                    top: 10,
                    left: 10,
                    right: 10,
                    child: Column(
                      children: [
                        Row(
                          children: List.generate(_stories.length, (index) {
                            return Expanded(
                              child: Container(
                                height: 3,
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 2),
                                decoration: BoxDecoration(
                                  color: index <= _currentIndex
                                      ? Colors.white
                                      : Colors.white24,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            );
                          }),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            UserAvatar(
                              user: user,
                              radius: 18,
                              backgroundColor: Colors.white24,
                              iconColor: Colors.white70,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                username,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            if (_isOwner)
                              IconButton(
                                onPressed: _showViewersSheet,
                                icon: const Icon(
                                  Icons.remove_red_eye_outlined,
                                  color: Colors.white,
                                ),
                              ),
                            if (_isOwner)
                              IconButton(
                                onPressed: _deleteCurrentStory,
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.white,
                                ),
                              ),
                            IconButton(
                              onPressed: () => Navigator.pop(context),
                              icon: const Icon(
                                Icons.close,
                                color: Colors.white,
                              ),
                            ),
                          ],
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