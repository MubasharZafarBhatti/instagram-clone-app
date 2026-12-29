import 'dart:async';

import 'package:flutter/material.dart';
import '../services/api_service.dart';

class SearchScreen extends StatefulWidget {
  final String currentUserId;
  final void Function(Map<String, dynamic> user) onUserSelected;

  const SearchScreen({
    super.key,
    required this.currentUserId,
    required this.onUserSelected,
  });

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final ApiService _apiService = ApiService();
  final TextEditingController _searchController = TextEditingController();

  List<dynamic> _searchResults = [];
  bool _isLoading = false;
  Timer? _searchDebounce;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Map<String, dynamic> _mapFrom(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    return {};
  }

  String _userIdFrom(Map<String, dynamic> user) {
    return (user['_id'] ?? user['id'] ?? '').toString();
  }

  String _fullMediaUrl(String mediaUrl) => ApiService.fullMediaUrl(mediaUrl);

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();

    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      _performSearch(value);
    });
  }

  Future<void> _performSearch(String searchText) async {
    final query = searchText.trim();

    if (query.isEmpty) {
      if (!mounted) return;

      setState(() {
        _searchResults = [];
        _isLoading = false;
      });

      return;
    }

    setState(() => _isLoading = true);

    final results = await _apiService.searchUsers(query, widget.currentUserId);

    if (!mounted) return;

    setState(() {
      _searchResults = results.where((user) {
        final userMap = _mapFrom(user);
        return _userIdFrom(userMap) != widget.currentUserId;
      }).toList();

      _isLoading = false;
    });
  }

  void _clearSearch() {
    _searchDebounce?.cancel();

    setState(() {
      _searchController.clear();
      _searchResults = [];
      _isLoading = false;
    });
  }

  Widget _buildUserAvatar(
    Map<String, dynamic> user,
    bool isDark,
    Color secondaryColor,
  ) {
    final profileImageUrl = (user['profileImageUrl'] ?? '').toString();

    if (profileImageUrl.isNotEmpty) {
      return CircleAvatar(
        radius: 24,
        backgroundColor: isDark ? Colors.grey[800] : Colors.grey[300],
        backgroundImage: NetworkImage(_fullMediaUrl(profileImageUrl)),
      );
    }

    return CircleAvatar(
      radius: 24,
      backgroundColor: secondaryColor.withValues(alpha: 0.18),
      child: Icon(Icons.person, color: secondaryColor),
    );
  }

  String _countText(List<dynamic> followers, List<dynamic> following) {
    return '${followers.length} followers • ${following.length} following';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = isDark ? Colors.white : Colors.black;
    final secondaryColor = isDark ? Colors.white60 : Colors.black54;

    return Scaffold(
      appBar: AppBar(
        title: TextFormField(
          controller: _searchController,
          autofocus: false,
          style: TextStyle(color: primaryColor),
          decoration: InputDecoration(
            hintText: 'Search profiles...',
            hintStyle: const TextStyle(color: Colors.grey),
            border: InputBorder.none,
            prefixIcon: const Icon(Icons.search, color: Colors.grey),
            suffixIcon: _searchController.text.trim().isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.close, color: Colors.grey),
                    onPressed: _clearSearch,
                  ),
          ),
          onChanged: (value) {
            setState(() {});
            _onSearchChanged(value);
          },
        ),
      ),
      body: _buildBody(
        isDark: isDark,
        primaryColor: primaryColor,
        secondaryColor: secondaryColor,
      ),
    );
  }

  Widget _buildBody({
    required bool isDark,
    required Color primaryColor,
    required Color secondaryColor,
  }) {
    final query = _searchController.text.trim();

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (query.isEmpty) {
      return Center(
        child: Text(
          'Search for people',
          style: TextStyle(color: secondaryColor),
        ),
      );
    }

    if (_searchResults.isEmpty) {
      return Center(
        child: Text(
          'No users found',
          style: TextStyle(color: secondaryColor),
        ),
      );
    }

    return ListView.separated(
      itemCount: _searchResults.length,
      separatorBuilder: (context, index) {
        return Divider(
          height: 1,
          color: isDark ? Colors.white10 : Colors.black12,
        );
      },
      itemBuilder: (context, index) {
        final user = _mapFrom(_searchResults[index]);

        final username = (user['username'] ?? 'unknown_user').toString();
        final email = (user['email'] ?? '').toString();
        final bio = (user['bio'] ?? '').toString();

        final followers = List<dynamic>.from(user['followers'] ?? []);
        final following = List<dynamic>.from(user['following'] ?? []);

        return ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 8,
          ),
          leading: _buildUserAvatar(user, isDark, secondaryColor),
          title: Text(
            username,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: primaryColor,
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (email.isNotEmpty)
                Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: secondaryColor),
                ),
              if (bio.isNotEmpty)
                Text(
                  bio,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: secondaryColor),
                ),
              Text(
                _countText(followers, following),
                style: TextStyle(
                  color: secondaryColor,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          onTap: () {
            widget.onUserSelected(user);
          },
        );
      },
    );
  }
}