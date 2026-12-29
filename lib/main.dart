import 'package:flutter/material.dart';
import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';
import 'screens/reels_screen.dart';
import 'screens/messages_screen.dart';
import 'screens/search_screen.dart';
import 'screens/profile_screen.dart';
import 'services/api_service.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  ThemeData _lightTheme() {
    return ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: Colors.white,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: IconThemeData(color: Colors.black),
        titleTextStyle: TextStyle(
          color: Colors.black,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Colors.white,
        selectedItemColor: Colors.black,
        unselectedItemColor: Colors.black54,
      ),
    );
  }

  ThemeData _darkTheme() {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: Colors.black,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.black,
        elevation: 0,
        iconTheme: IconThemeData(color: Colors.white),
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Colors.black,
        selectedItemColor: Colors.white,
        unselectedItemColor: Colors.white54,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.system,
      theme: _lightTheme(),
      darkTheme: _darkTheme(),
      home: const AuthScreen(),
    );
  }
}

class MainNavigationScreen extends StatefulWidget {
  final Map<String, dynamic> loggedInUser;

  const MainNavigationScreen({
    super.key,
    required this.loggedInUser,
  });

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _selectedIndex = 0;

  late Map<String, dynamic> _loggedInUser;

  Map<String, dynamic>? _openedProfileUser;
  Map<String, dynamic>? _messageUser;

  @override
  void initState() {
    super.initState();
    _loggedInUser = _normalizeUser(widget.loggedInUser);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshLoggedInUserFromServer();
    });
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

  String get _currentUserId {
    return (_loggedInUser['_id'] ?? _loggedInUser['id'] ?? '').toString();
  }

  Future<void> _refreshLoggedInUserFromServer() async {
    if (_currentUserId.isEmpty || _currentUserId == 'mock_user_id_123') return;

    final freshUser = await ApiService().getUserById(_currentUserId);

    if (!mounted || freshUser == null) return;

    setState(() {
      _loggedInUser = _normalizeUser(freshUser);

      final openedUser = _openedProfileUser;
      if (openedUser != null) {
        final openedId = (openedUser['_id'] ?? openedUser['id'] ?? '').toString();

        if (openedId == _currentUserId) {
          _openedProfileUser = _loggedInUser;
        }
      }
    });
  }

  Future<void> _openUserProfile(Map<String, dynamic> user) async {
    final userId = (user['_id'] ?? user['id'] ?? '').toString();

    if (userId.isEmpty) return;

    setState(() {
      _openedProfileUser = _normalizeUser(user);
      _selectedIndex = 4;
    });

    final freshUser = await ApiService().getUserById(userId);

    if (!mounted || freshUser == null) return;

    setState(() {
      _openedProfileUser = _normalizeUser(freshUser);
    });
  }

  void _updateLoggedInUser(Map<String, dynamic> updatedUser) {
    setState(() {
      _loggedInUser = _normalizeUser(updatedUser);

      final openedUser = _openedProfileUser;
      if (openedUser != null) {
        final openedId = (openedUser['_id'] ?? openedUser['id'] ?? '').toString();

        if (openedId == _currentUserId) {
          _openedProfileUser = _loggedInUser;
        }
      }
    });
  }

  void _openMessagesWithUser(Map<String, dynamic> user) {
    setState(() {
      _messageUser = _normalizeUser(user);
      _selectedIndex = 2;
    });
  }

  void _onBottomNavTap(int index) {
    setState(() {
      _selectedIndex = index;

      if (index == 4) {
        _openedProfileUser = null;
      }

      if (index != 2) {
        _messageUser = null;
      }
    });

    if (index == 4) {
      _refreshLoggedInUserFromServer();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_currentUserId.isEmpty || _currentUserId == 'mock_user_id_123') {
      return const AuthScreen();
    }

    final List<Widget> screens = [
      HomeScreen(currentUserId: _currentUserId),
      ReelsScreen(currentUserId: _currentUserId),
      MessagesScreen(
        currentUserId: _currentUserId,
        initialUser: _messageUser,
      ),
      SearchScreen(
        currentUserId: _currentUserId,
        onUserSelected: _openUserProfile,
      ),
      ProfileScreen(
        userData: _openedProfileUser ?? _loggedInUser,
        currentUserId: _currentUserId,
        onCurrentUserChanged: _updateLoggedInUser,
        onOpenProfile: _openUserProfile,
        onMessagePressed: _openMessagesWithUser,
      ),
    ];

    return Scaffold(
      body: screens[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        showSelectedLabels: false,
        showUnselectedLabels: false,
        currentIndex: _selectedIndex,
        onTap: _onBottomNavTap,
        items: [
          BottomNavigationBarItem(
            icon: const Icon(Icons.home_outlined),
            activeIcon: Icon(
              Icons.home,
              color: isDark ? Colors.white : Colors.black,
            ),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.slideshow),
            activeIcon: Icon(
              Icons.movie_creation,
              color: isDark ? Colors.white : Colors.black,
            ),
            label: 'Reels',
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.chat_bubble_outline),
            activeIcon: Icon(
              Icons.chat_bubble,
              color: isDark ? Colors.white : Colors.black,
            ),
            label: 'Messages',
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.search),
            activeIcon: Icon(
              Icons.search_rounded,
              color: isDark ? Colors.white : Colors.black,
            ),
            label: 'Search',
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.account_circle_outlined),
            activeIcon: Icon(
              Icons.account_circle,
              color: isDark ? Colors.white : Colors.black,
            ),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}