import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../main.dart';
import '../services/api_service.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool isLoginMode = true;
  bool isLoading = false;
  bool isCheckingSession = true;
  bool _obscurePassword = true;

  final _formKey = GlobalKey<FormState>();
  final ApiService _apiService = ApiService();

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _usernameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _checkExistingLoginSession();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _usernameController.dispose();
    super.dispose();
  }

  Map<String, dynamic> _normalizeUser(Map<String, dynamic> user) {
    final id = (
      user['_id'] ??
      user['id'] ??
      user['userId'] ??
      ''
    ).toString();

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

  Future<void> _checkExistingLoginSession() async {
    final prefs = await SharedPreferences.getInstance();

    // Remove profile information stored by older builds.
    for (final key in ['isLoggedIn', 'currentUserId', 'currentUsername', 'currentUserEmail']) {
      await prefs.remove(key);
    }
    if (mounted) setState(() => isCheckingSession = false);
  }

  Future<Map<String, dynamic>?> _getUserFromAuthResponse(
    Map<String, dynamic> result,
  ) async {
    final data = Map<String, dynamic>.from(result['data'] ?? {});
    final userFromResponse = Map<String, dynamic>.from(data['user'] ?? data);

    final userId = (
      userFromResponse['_id'] ??
      userFromResponse['id'] ??
      userFromResponse['userId'] ??
      data['userId'] ??
      ''
    ).toString();

    if (userId.isEmpty || userId == 'mock_user_id_123') {
      return null;
    }

    userFromResponse['_id'] = userId;
    userFromResponse['id'] = userId;
    userFromResponse['username'] ??= _usernameController.text.trim();
    userFromResponse['email'] ??= _emailController.text.trim();
    userFromResponse['bio'] ??= '';
    userFromResponse['profileImageUrl'] ??= '';
    userFromResponse['followers'] ??= [];
    userFromResponse['following'] ??= [];
    userFromResponse['posts'] ??= [];

    final freshUser = await _apiService.getUserById(userId);

    if (freshUser != null) {
      return _normalizeUser(freshUser);
    }

    return _normalizeUser(userFromResponse);
  }

  Future<void> _submitAuthForm() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => isLoading = true);

    Map<String, dynamic> result;

    if (isLoginMode) {
      result = await _apiService.loginUser(
        _emailController.text.trim(),
        _passwordController.text.trim(),
      );
    } else {
      result = await _apiService.registerUser(
        _usernameController.text.trim(),
        _emailController.text.trim(),
        _passwordController.text.trim(),
      );
    }

    if (!mounted) return;

    if (result['success'] != true) {
      setState(() => isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result['error'] ?? 'Authentication failed'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    final user = await _getUserFromAuthResponse(result);

    if (!mounted) return;

    setState(() => isLoading = false);

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('User ID missing. Please login again.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }


    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isLoginMode ? 'Welcome back!' : 'Account created successfully!',
        ),
        backgroundColor: Colors.green,
      ),
    );

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => MainNavigationScreen(
          loggedInUser: user,
        ),
      ),
    );
  }

  void _switchAuthMode() {
    setState(() {
      isLoginMode = !isLoginMode;
      _formKey.currentState?.reset();

      if (isLoginMode) {
        _usernameController.clear();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryTextColor = isDark ? Colors.white : Colors.black;
    final inputBorderColor = isDark ? Colors.white24 : Colors.black12;

    if (isCheckingSession) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 30.0),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Instagram',
                    style: TextStyle(
                      fontFamily: 'Billboard',
                      fontSize: 42,
                      fontWeight: FontWeight.bold,
                      color: primaryTextColor,
                    ),
                  ),
                  const SizedBox(height: 40),

                  if (!isLoginMode) ...[
                    TextFormField(
                      controller: _usernameController,
                      style: TextStyle(color: primaryTextColor),
                      decoration: InputDecoration(
                        labelText: 'Username',
                        labelStyle: const TextStyle(color: Colors.grey),
                        enabledBorder: OutlineInputBorder(
                          borderSide: BorderSide(color: inputBorderColor),
                        ),
                        focusedBorder: const OutlineInputBorder(
                          borderSide: BorderSide(color: Colors.blue),
                        ),
                        border: const OutlineInputBorder(),
                      ),
                      validator: (val) {
                        if (isLoginMode) return null;

                        if (val == null || val.trim().isEmpty) {
                          return 'Please enter a username';
                        }

                        if (val.trim().length < 3) {
                          return 'Username must be at least 3 characters';
                        }

                        return null;
                      },
                    ),
                    const SizedBox(height: 15),
                  ],

                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    style: TextStyle(color: primaryTextColor),
                    decoration: InputDecoration(
                      labelText: 'Email Address',
                      labelStyle: const TextStyle(color: Colors.grey),
                      enabledBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: inputBorderColor),
                      ),
                      focusedBorder: const OutlineInputBorder(
                        borderSide: BorderSide(color: Colors.blue),
                      ),
                      border: const OutlineInputBorder(),
                    ),
                    validator: (val) {
                      final email = val?.trim() ?? '';

                      if (email.isEmpty) {
                        return 'Please enter your email';
                      }

                      if (!email.contains('@') || !email.contains('.')) {
                        return 'Please enter a valid email';
                      }

                      return null;
                    },
                  ),
                  const SizedBox(height: 15),

                  TextFormField(
  controller: _passwordController,
  obscureText: _obscurePassword,
  style: TextStyle(color: primaryTextColor),
  decoration: InputDecoration(
    labelText: 'Password',
    labelStyle: const TextStyle(color: Colors.grey),
    suffixIcon: IconButton(
      icon: Icon(
        _obscurePassword ? Icons.visibility_off : Icons.visibility,
        color: Colors.grey,
      ),
      onPressed: () {
        setState(() {
          _obscurePassword = !_obscurePassword;
        });
      },
    ),
    enabledBorder: OutlineInputBorder(
      borderSide: BorderSide(color: inputBorderColor),
    ),
    focusedBorder: const OutlineInputBorder(
      borderSide: BorderSide(color: Colors.blue),
    ),
    border: const OutlineInputBorder(),
  ),
  validator: (val) {
    if (val == null || val.isEmpty) {
      return 'Please enter your password';
    }

    if (val.length < 6) {
      return 'Password must be at least 6 characters';
    }

    return null;
  },
),
                  const SizedBox(height: 25),

                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: isLoading ? null : _submitAuthForm,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        disabledBackgroundColor: Colors.blue.withValues(alpha: 0.6),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                      child: isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : Text(
                              isLoginMode ? 'Log In' : 'Sign Up',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  TextButton(
                    onPressed: isLoading ? null : _switchAuthMode,
                    child: Text(
                      isLoginMode
                          ? "Don't have an account? Sign Up"
                          : "Already have an account? Log In",
                      style: const TextStyle(
                        color: Colors.blue,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}