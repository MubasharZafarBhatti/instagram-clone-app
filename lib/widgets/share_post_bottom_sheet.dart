import 'package:flutter/material.dart';

import '../services/api_service.dart';
import 'user_avatar.dart';

class SharePostBottomSheet extends StatefulWidget {
  final String currentUserId;
  final String postId;
  final String successText;

  const SharePostBottomSheet({
    super.key,
    required this.currentUserId,
    required this.postId,
    this.successText = 'Post sent',
  });

  @override
  State<SharePostBottomSheet> createState() => _SharePostBottomSheetState();
}

class _SharePostBottomSheetState extends State<SharePostBottomSheet> {
  final ApiService _apiService = ApiService();

  List<dynamic> _friends = [];
  bool _isLoading = true;
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _loadFriends();
  }

  Map<String, dynamic> _mapFrom(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    return {};
  }

  String _idFrom(dynamic user) {
    if (user is Map) {
      return (user['_id'] ?? user['id'] ?? '').toString();
    }

    return user.toString();
  }

  Future<void> _loadFriends() async {
    final friends = await _apiService.getFollowingUsers(widget.currentUserId);

    if (!mounted) return;

    setState(() {
      _friends = friends;
      _isLoading = false;
    });
  }

  Future<void> _sendToUser(Map<String, dynamic> user) async {
    if (_isSending) return;

    final receiverId = _idFrom(user);

    if (receiverId.isEmpty) return;

    setState(() => _isSending = true);

    final response = await _apiService.sendPostToFriend(
      senderId: widget.currentUserId,
      receiverId: receiverId,
      postId: widget.postId,
    );

    if (!mounted) return;

    setState(() => _isSending = false);

    if (response['success'] == true) {
      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${widget.successText} to ${user['username'] ?? 'friend'}'),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(response['error'] ?? 'Could not send'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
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
            'Send to',
            style: TextStyle(
              color: primaryColor,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _friends.isEmpty
                    ? Center(
                        child: Text(
                          'Follow users first to send posts.',
                          style: TextStyle(color: secondaryColor),
                        ),
                      )
                    : ListView.builder(
                        itemCount: _friends.length,
                        itemBuilder: (context, index) {
                          final user = _mapFrom(_friends[index]);

                          return ListTile(
                            leading: UserAvatar(
                              user: user,
                              radius: 24,
                            ),
                            title: Text(
                              user['username'] ?? 'user',
                              style: TextStyle(
                                color: primaryColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Text(
                              user['email'] ?? '',
                              style: TextStyle(color: secondaryColor),
                            ),
                            trailing: _isSending
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(
                                    Icons.send,
                                    color: Colors.blue,
                                  ),
                            onTap: () => _sendToUser(user),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}