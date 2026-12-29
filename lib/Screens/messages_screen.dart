import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../widgets/user_avatar.dart';
import 'post_detail_screen.dart';

class MessagesScreen extends StatefulWidget {
  final String currentUserId;
  final Map<String, dynamic>? initialUser;

  const MessagesScreen({
    super.key,
    required this.currentUserId,
    this.initialUser,
  });

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  final ApiService _apiService = ApiService();
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _messagesScrollController = ScrollController();

  List<dynamic> _chats = [];
  List<dynamic> _messages = [];

  bool _isLoadingChats = true;
  bool _isLoadingMessages = false;
  bool _isSending = false;

  Map<String, dynamic>? _selectedChat;
  Map<String, dynamic>? _selectedUser;

  @override
  void initState() {
    super.initState();
    _loadChats();

    if (widget.initialUser != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _startChatWithUser(widget.initialUser!);
      });
    }
  }

  @override
  void didUpdateWidget(covariant MessagesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    final oldUserId = (
      oldWidget.initialUser?['_id'] ??
      oldWidget.initialUser?['id'] ??
      ''
    ).toString();

    final newUserId = (
      widget.initialUser?['_id'] ??
      widget.initialUser?['id'] ??
      ''
    ).toString();

    if (newUserId.isNotEmpty && newUserId != oldUserId) {
      _startChatWithUser(widget.initialUser!);
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _messagesScrollController.dispose();
    super.dispose();
  }

  Map<String, dynamic> _mapFrom(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    return {};
  }

  String _userIdFrom(dynamic user) {
    if (user is Map) {
      return (user['_id'] ?? user['id'] ?? '').toString();
    }

    return user.toString();
  }

  String _usernameFrom(dynamic user) {
    if (user is Map) {
      return (user['username'] ?? 'unknown_user').toString();
    }

    return 'unknown_user';
  }

  String _fullMediaUrl(String mediaUrl) {
    return ApiService.fullMediaUrl(mediaUrl);
  }

  String _formatMessageTime(dynamic value) {
    if (value == null) return '';

    final date = DateTime.tryParse(value.toString());

    if (date == null) return '';

    final localDate = date.toLocal();
    final hour = localDate.hour % 12 == 0 ? 12 : localDate.hour % 12;
    final minute = localDate.minute.toString().padLeft(2, '0');
    final suffix = localDate.hour >= 12 ? 'PM' : 'AM';

    return '$hour:$minute $suffix';
  }

  List<dynamic> _sortMessagesByTime(List<dynamic> messages) {
    final sortedMessages = List<dynamic>.from(messages);

    sortedMessages.sort((a, b) {
      final first = _mapFrom(a);
      final second = _mapFrom(b);

      final firstDate = DateTime.tryParse(
        (first['createdAt'] ?? '').toString(),
      );

      final secondDate = DateTime.tryParse(
        (second['createdAt'] ?? '').toString(),
      );

      if (firstDate == null && secondDate == null) return 0;
      if (firstDate == null) return -1;
      if (secondDate == null) return 1;

      return firstDate.compareTo(secondDate);
    });

    return sortedMessages;
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_messagesScrollController.hasClients) return;

      _messagesScrollController.animateTo(
        _messagesScrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _loadChats() async {
    if (mounted) {
      setState(() => _isLoadingChats = true);
    }

    final chats = await _apiService.getUserChats(widget.currentUserId);

    if (!mounted) return;

    setState(() {
      _chats = chats;
      _isLoadingChats = false;
    });
  }

  Future<void> _startChatWithUser(Map<String, dynamic> user) async {
    final targetUserId = _userIdFrom(user);

    if (targetUserId.isEmpty || targetUserId == widget.currentUserId) return;

    setState(() {
      _selectedUser = user;
      _selectedChat = null;
      _messages = [];
      _isLoadingMessages = true;
    });

    final response = await _apiService.startChat(
      widget.currentUserId,
      targetUserId,
    );

    if (!mounted) return;

    if (response['success'] == true && response['chat'] != null) {
      final chat = _mapFrom(response['chat']);
      final otherUser = _mapFrom(chat['otherUser']).isNotEmpty
          ? _mapFrom(chat['otherUser'])
          : user;

      setState(() {
        _selectedChat = chat;
        _selectedUser = otherUser;
      });

      await _loadMessages((chat['_id'] ?? chat['id']).toString());
      await _loadChats();
    } else {
      setState(() {
        _isLoadingMessages = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(response['error'] ?? 'Could not start chat'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  Future<void> _openExistingChat(Map<String, dynamic> chat) async {
    final otherUser = _mapFrom(chat['otherUser']);

    setState(() {
      _selectedChat = chat;
      _selectedUser = otherUser;
      _messages = [];
      _isLoadingMessages = true;
    });

    final chatId = (chat['_id'] ?? chat['id'] ?? '').toString();

    if (chatId.isEmpty) {
      setState(() => _isLoadingMessages = false);
      return;
    }

    await _loadMessages(chatId);
  }

  Future<void> _loadMessages(String chatId) async {
    final messages = await _apiService.getChatMessages(chatId);

    if (!mounted) return;

    setState(() {
      _messages = _sortMessagesByTime(messages);
      _isLoadingMessages = false;
    });

    _scrollToBottom();
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();

    if (text.isEmpty || _selectedChat == null || _isSending) return;

    final chatId = (
      _selectedChat!['_id'] ??
      _selectedChat!['id'] ??
      ''
    ).toString();

    if (chatId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Chat ID missing. Please reopen the chat.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() => _isSending = true);

    final response = await _apiService.sendMessage(
      chatId,
      widget.currentUserId,
      text,
    );

    if (!mounted) return;

    if (response['success'] == true && response['message'] != null) {
      _messageController.clear();

      final newMessage = response['message'];

      setState(() {
        _messages = _sortMessagesByTime([
          ..._messages,
          newMessage,
        ]);
        _isSending = false;
      });

      _scrollToBottom();
      await _loadChats();
    } else {
      setState(() => _isSending = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(response['error'] ?? 'Could not send message'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  void _closeChat() {
    setState(() {
      _selectedChat = null;
      _selectedUser = null;
      _messages = [];
      _isLoadingMessages = false;
      _isSending = false;
    });
  }

  void _openSharedPost(Map<String, dynamic> post) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PostDetailScreen(
          currentUserId: widget.currentUserId,
          initialPost: post,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_selectedChat != null || _selectedUser != null) {
      return _buildChatScreen();
    }

    return _buildChatsList();
  }

  Widget _buildChatsList() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = isDark ? Colors.white : Colors.black;
    final secondaryColor = isDark ? Colors.white60 : Colors.black54;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Messages',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: primaryColor,
          ),
        ),
      ),
      body: _isLoadingChats
          ? const Center(child: CircularProgressIndicator())
          : _chats.isEmpty
              ? RefreshIndicator(
                  onRefresh: _loadChats,
                  child: ListView(
                    children: [
                      SizedBox(
                        height: MediaQuery.of(context).size.height * 0.65,
                        child: Center(
                          child: Text(
                            'No active conversations.',
                            style: TextStyle(color: secondaryColor),
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadChats,
                  child: ListView.builder(
                    itemCount: _chats.length,
                    itemBuilder: (context, index) {
                      final chat = _mapFrom(_chats[index]);
                      final otherUser = _mapFrom(chat['otherUser']);
                      final lastMessage =
                          (chat['lastMessage'] ?? '').toString();
                      final lastMessageAt = chat['lastMessageAt'];

                      return ListTile(
                        leading: UserAvatar(
                          user: otherUser,
                          radius: 25,
                        ),
                        title: Text(
                          _usernameFrom(otherUser),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: primaryColor,
                          ),
                        ),
                        subtitle: Text(
                          lastMessage.isEmpty
                              ? 'Start conversation'
                              : lastMessage,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: secondaryColor),
                        ),
                        trailing: Text(
                          _formatMessageTime(lastMessageAt),
                          style: TextStyle(
                            color: secondaryColor,
                            fontSize: 12,
                          ),
                        ),
                        onTap: () => _openExistingChat(chat),
                      );
                    },
                  ),
                ),
    );
  }

  Widget _buildTextMessageBubble({
    required Map<String, dynamic> message,
    required bool isMe,
    required bool isDark,
    required Color primaryColor,
    required Color secondaryColor,
  }) {
    final text = (message['text'] ?? '').toString();
    final createdAt = message['createdAt'];

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 8,
        ),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.72,
        ),
        decoration: BoxDecoration(
          color: isMe
              ? Colors.blue
              : isDark
                  ? Colors.grey[850]
                  : Colors.grey[200],
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isMe ? 16 : 4),
            bottomRight: Radius.circular(isMe ? 4 : 16),
          ),
        ),
        child: Column(
          crossAxisAlignment:
              isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(
              text,
              style: TextStyle(
                color: isMe ? Colors.white : primaryColor,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _formatMessageTime(createdAt),
              style: TextStyle(
                color: isMe ? Colors.white70 : secondaryColor,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSharedPostBubble({
    required Map<String, dynamic> message,
    required Map<String, dynamic> post,
    required bool isMe,
    required bool isDark,
    required Color primaryColor,
    required Color secondaryColor,
  }) {
    final postOwner = _mapFrom(post['user']);
    final ownerUsername = _usernameFrom(postOwner);
    final mediaUrl = (post['mediaUrl'] ?? '').toString();
    final mediaType = (post['mediaType'] ?? 'image').toString();
    final caption = (post['caption'] ?? '').toString();
    final createdAt = message['createdAt'];

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onTap: () => _openSharedPost(post),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.78,
          ),
          decoration: BoxDecoration(
            color: isMe
                ? Colors.blue.withValues(alpha: 0.12)
                : isDark
                    ? Colors.grey[900]
                    : Colors.grey[100],
            border: Border.all(
              color: isDark ? Colors.white12 : Colors.black12,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ListTile(
                dense: true,
                leading: UserAvatar(
                  user: postOwner,
                  radius: 18,
                ),
                title: Text(
                  ownerUsername,
                  style: TextStyle(
                    color: primaryColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: Text(
                  'Shared post',
                  style: TextStyle(color: secondaryColor),
                ),
              ),
              Container(
                height: 190,
                width: double.infinity,
                color: Colors.black,
                child: mediaUrl.isEmpty
                    ? const Center(
                        child: Icon(
                          Icons.image,
                          color: Colors.white54,
                          size: 44,
                        ),
                      )
                    : mediaType == 'video'
                        ? Stack(
                            alignment: Alignment.center,
                            children: [
                              const Icon(
                                Icons.play_circle_fill,
                                color: Colors.white,
                                size: 64,
                              ),
                              Positioned(
                                bottom: 8,
                                left: 8,
                                child: Text(
                                  'Tap to open video',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.8),
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          )
                        : Image.network(
                            _fullMediaUrl(mediaUrl),
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return const Center(
                                child: Icon(
                                  Icons.broken_image,
                                  color: Colors.white54,
                                  size: 44,
                                ),
                              );
                            },
                          ),
              ),
              if (caption.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 0),
                  child: Text(
                    caption,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: primaryColor),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
                child: Text(
                  _formatMessageTime(createdAt),
                  style: TextStyle(
                    color: secondaryColor,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMessageItem(
    Map<String, dynamic> message,
    bool isDark,
    Color primaryColor,
    Color secondaryColor,
  ) {
    final sender = message['sender'];
    final senderId = _userIdFrom(sender);
    final isMe = senderId == widget.currentUserId;

    final messageType = (message['messageType'] ?? 'text').toString();
    final sharedPost = _mapFrom(message['sharedPost']);

    if (messageType == 'post' && sharedPost.isNotEmpty) {
      return _buildSharedPostBubble(
        message: message,
        post: sharedPost,
        isMe: isMe,
        isDark: isDark,
        primaryColor: primaryColor,
        secondaryColor: secondaryColor,
      );
    }

    return _buildTextMessageBubble(
      message: message,
      isMe: isMe,
      isDark: isDark,
      primaryColor: primaryColor,
      secondaryColor: secondaryColor,
    );
  }

  Widget _buildChatScreen() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = isDark ? Colors.white : Colors.black;
    final secondaryColor = isDark ? Colors.white60 : Colors.black54;

    final username = _usernameFrom(_selectedUser);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: primaryColor),
          onPressed: _closeChat,
        ),
        title: Row(
          children: [
            UserAvatar(
              user: _selectedUser,
              radius: 18,
            ),
            const SizedBox(width: 10),
            Text(
              username,
              style: TextStyle(
                color: primaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: _isLoadingMessages
                ? const Center(child: CircularProgressIndicator())
                : _messages.isEmpty
                    ? Center(
                        child: Text(
                          'No messages yet. Say hello!',
                          style: TextStyle(color: secondaryColor),
                        ),
                      )
                    : ListView.builder(
                        controller: _messagesScrollController,
                        padding: const EdgeInsets.all(12),
                        itemCount: _messages.length,
                        itemBuilder: (context, index) {
                          final message = _mapFrom(_messages[index]);

                          return _buildMessageItem(
                            message,
                            isDark,
                            primaryColor,
                            secondaryColor,
                          );
                        },
                      ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: isDark ? Colors.black : Colors.white,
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
                      controller: _messageController,
                      style: TextStyle(color: primaryColor),
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      decoration: InputDecoration(
                        hintText: 'Message...',
                        hintStyle: TextStyle(color: secondaryColor),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                      ),
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: _isSending ? null : _sendMessage,
                    icon: _isSending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send, color: Colors.blue),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}