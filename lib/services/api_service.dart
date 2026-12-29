import 'package:dio/dio.dart';
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mime/mime.dart';

class ApiService {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://example.invalid/api',
  );

  static String get serverUrl => baseUrl.replaceFirst(RegExp(r'/api/?$'), '');

  static String fullMediaUrl(String mediaUrl) {
    final uri = Uri.tryParse(mediaUrl);
    if (uri == null || mediaUrl.isEmpty || uri.userInfo.isNotEmpty) return '';
    if (uri.hasAuthority || uri.hasScheme) {
      if (uri.scheme != 'https') return '';
      if (uri.host != 'res.cloudinary.com' && uri.origin != Uri.parse(baseUrl).origin) return '';
      return uri.toString();
    }
    return Uri.parse(serverUrl).resolveUri(uri).toString();
  }

  // Sessions live only in memory and are shared across screens.
  static String? _token;

  Future<void> logout() async {
    try {
      if (_token != null) await _dio.post('/users/logout');
    } on DioException {
      // Local logout still succeeds when offline.
    } finally {
      _token = null;
    }
  }

  static final Dio _dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      followRedirects: false,
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 20),
      sendTimeout: const Duration(seconds: 30),
    ),
  )..interceptors.add(InterceptorsWrapper(
    onRequest: (options, handler) {
      if (options.uri.scheme != 'https' ||
          options.uri.origin != Uri.parse(baseUrl).origin) {
        return handler.reject(DioException(requestOptions: options));
      }
      if (_token != null) options.headers['Authorization'] = 'Bearer $_token';
      handler.next(options);
    },
  ));

  String _errorMessage(DioException e, String fallback) {
    final data = e.response?.data;

    if (data is Map && data['error'] != null) {
      return data['error'].toString();
    }

    if (data is Map && data['message'] != null) {
      return data['message'].toString();
    }

    return fallback;
  }

  Future<MultipartFile> _xFileToMultipartFile(XFile file) async {
    final bytes = await file.readAsBytes();

    final detectedMimeType =
        file.mimeType ?? lookupMimeType(file.name, headerBytes: bytes);

    final mimeType = detectedMimeType ?? 'application/octet-stream';
    final mimeParts = mimeType.split('/');

    return MultipartFile.fromBytes(
      bytes,
      filename: 'media.' + mimeType.split('/').last,
      contentType: MediaType(
        mimeParts[0],
        mimeParts.length > 1 ? mimeParts[1] : 'octet-stream',
      ),
    );
  }

  // =========================
  // AUTH
  // =========================

  Future<Map<String, dynamic>> registerUser(
    String username,
    String email,
    String password,
  ) async {
    try {
      final response = await _dio.post('/users/register', data: {
        'username': username,
        'email': email,
        'password': password,
      });
      final token = response.data['token'];
      if (token is! String || token.isEmpty) {
        return {'success': false, 'error': 'This server requires an update.'};
      }
      _token = token;

      return {
        'success': true,
        'data': response.data,
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _errorMessage(e, 'Registration failed'),
      };
    }
  }

  Future<Map<String, dynamic>> loginUser(
    String email,
    String password,
  ) async {
    try {
      final response = await _dio.post('/users/login', data: {
        'email': email,
        'password': password,
      });
      final token = response.data['token'];
      if (token is! String || token.isEmpty) {
        return {'success': false, 'error': 'This server requires an update.'};
      }
      _token = token;

      return {
        'success': true,
        'data': response.data,
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _errorMessage(e, 'Login failed'),
      };
    }
  }

  // =========================
  // USERS / PROFILE
  // =========================

  Future<Map<String, dynamic>?> getUserById(String userId) async {
    try {
      final response = await _dio.get('/users/$userId');
      return Map<String, dynamic>.from(response.data);
    } on DioException {
      return null;
    }
  }

  Future<List<dynamic>> searchUsers(
    String query,
    String currentUserId,
  ) async {
    try {
      final response = await _dio.get(
        '/users/search',
        queryParameters: {
          'query': query,
          'currentUserId': currentUserId,
        },
      );

      return response.data is List ? response.data : [];
    } on DioException {
      return [];
    }
  }

  Future<List<dynamic>> getFollowingUsers(String userId) async {
    final user = await getUserById(userId);

    if (user == null) return [];

    return List<dynamic>.from(user['following'] ?? []);
  }

  Future<Map<String, dynamic>> toggleFollow(
    String currentUserId,
    String targetUserId,
  ) async {
    try {
      final response = await _dio.post('/users/follow', data: {
        'currentUserId': currentUserId,
        'targetUserId': targetUserId,
      });

      return Map<String, dynamic>.from(response.data);
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _errorMessage(e, 'Follow action failed'),
      };
    }
  }

  Future<Map<String, dynamic>> updateProfile(
    String userId,
    String username,
    String bio, {
    XFile? profileImage,
  }) async {
    try {
      final formData = FormData.fromMap({
        'userId': userId,
        'username': username,
        'bio': bio,
        if (profileImage != null)
          'profileImage': await _xFileToMultipartFile(profileImage),
      });

      final response = await _dio.put(
        '/users/update-profile',
        data: formData,
      );

      return Map<String, dynamic>.from(response.data);
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _errorMessage(e, 'Profile modification error'),
      };
    }
  }

  // =========================
  // POSTS / HOME FEED
  // =========================

  Future<List<dynamic>> getHomeFeed() async {
    try {
      final response = await _dio.get('/posts/feed');
      return response.data is List ? response.data : [];
    } on DioException {
      return [];
    }
  }

  Future<List<dynamic>> getUserPosts(String userId) async {
    try {
      final response = await _dio.get('/posts/user/$userId');
      return response.data is List ? response.data : [];
    } on DioException {
      return [];
    }
  }

  Future<Map<String, dynamic>> uploadPost({
    required String userId,
    required XFile mediaFile,
    required String mediaType,
    String caption = '',
  }) async {
    try {
      final formData = FormData.fromMap({
        'userId': userId,
        'caption': caption,
        'mediaType': mediaType,
        'media': await _xFileToMultipartFile(mediaFile),
      });

      final response = await _dio.post(
        '/posts/upload',
        data: formData,
      );

      return Map<String, dynamic>.from(response.data);
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _errorMessage(e, 'Post upload failed'),
      };
    }
  }

  Future<Map<String, dynamic>> togglePostLike({
    required String postId,
    required String userId,
  }) async {
    try {
      final response = await _dio.post('/posts/$postId/like', data: {
        'userId': userId,
      });

      return Map<String, dynamic>.from(response.data);
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _errorMessage(e, 'Like action failed'),
      };
    }
  }

  Future<Map<String, dynamic>> addComment({
    required String postId,
    required String userId,
    required String text,
  }) async {
    try {
      final response = await _dio.post('/posts/$postId/comment', data: {
        'userId': userId,
        'text': text,
      });

      return Map<String, dynamic>.from(response.data);
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _errorMessage(e, 'Could not add comment'),
      };
    }
  }

  Future<Map<String, dynamic>?> getPostById(String postId) async {
    try {
      final response = await _dio.get('/posts/$postId');
      return Map<String, dynamic>.from(response.data);
    } on DioException {
      return null;
    }
  }

  Future<Map<String, dynamic>> sendPostToFriend({
    required String senderId,
    required String receiverId,
    required String postId,
  }) async {
    try {
      final response = await _dio.post('/messages/send-post', data: {
        'senderId': senderId,
        'receiverId': receiverId,
        'postId': postId,
      });

      return Map<String, dynamic>.from(response.data);
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _errorMessage(e, 'Could not send post'),
      };
    }
  }

  // =========================
  // STORIES
  // =========================

  Future<List<dynamic>> getStoriesFeed(String userId) async {
    try {
      final response = await _dio.get('/stories/feed/$userId');
      return response.data is List ? response.data : [];
    } on DioException {
      return [];
    }
  }

  Future<List<dynamic>> getUserStories(String userId) async {
    try {
      final response = await _dio.get('/stories/user/$userId');
      return response.data is List ? response.data : [];
    } on DioException {
      return [];
    }
  }

  Future<Map<String, dynamic>> uploadStory({
    required String userId,
    required XFile mediaFile,
    required String mediaType,
  }) async {
    try {
      final formData = FormData.fromMap({
        'userId': userId,
        'mediaType': mediaType,
        'storyMedia': await _xFileToMultipartFile(mediaFile),
      });

      final response = await _dio.post(
        '/stories/upload',
        data: formData,
      );

      return Map<String, dynamic>.from(response.data);
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _errorMessage(e, 'Story upload failed'),
      };
    }
  }

  Future<Map<String, dynamic>> markStoryViewed({
    required String storyId,
    required String userId,
  }) async {
    try {
      final response = await _dio.post('/stories/$storyId/view', data: {
        'userId': userId,
      });

      return Map<String, dynamic>.from(response.data);
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _errorMessage(e, 'Could not mark story as viewed'),
      };
    }
  }

  Future<Map<String, dynamic>> getStoryViewers(String storyId) async {
    try {
      final response = await _dio.get('/stories/$storyId/viewers');
      return Map<String, dynamic>.from(response.data);
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _errorMessage(e, 'Could not fetch story viewers'),
        'viewers': [],
      };
    }
  }

  Future<Map<String, dynamic>> deleteStory({
    required String storyId,
    required String userId,
  }) async {
    try {
      final response = await _dio.delete('/stories/$storyId', data: {
        'userId': userId,
      });

      return Map<String, dynamic>.from(response.data);
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _errorMessage(e, 'Could not delete story'),
      };
    }
  }

  // =========================
  // REELS
  // =========================

  Future<List<dynamic>> getReels() async {
    try {
      final response = await _dio.get('/posts/reels');
      return response.data is List ? response.data : [];
    } on DioException {
      return [];
    }
  }

  // =========================
  // CHATS / MESSAGES
  // =========================

  Future<List<dynamic>> getUserChats(String currentUserId) async {
    try {
      final response = await _dio.get('/chats/$currentUserId');
      return response.data is List ? response.data : [];
    } on DioException {
      return [];
    }
  }

  Future<Map<String, dynamic>> startChat(
    String currentUserId,
    String targetUserId,
  ) async {
    try {
      final response = await _dio.post('/chats/start', data: {
        'currentUserId': currentUserId,
        'targetUserId': targetUserId,
      });

      return Map<String, dynamic>.from(response.data);
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _errorMessage(e, 'Could not start chat'),
      };
    }
  }

  Future<List<dynamic>> getChatMessages(String chatId) async {
    try {
      final response = await _dio.get('/messages/$chatId');
      return response.data is List ? response.data : [];
    } on DioException {
      return [];
    }
  }

  Future<Map<String, dynamic>> sendMessage(
    String chatId,
    String senderId,
    String text,
  ) async {
    try {
      final response = await _dio.post('/messages/send', data: {
        'chatId': chatId,
        'senderId': senderId,
        'text': text,
      });

      return Map<String, dynamic>.from(response.data);
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _errorMessage(e, 'Could not send message'),
      };
    }
  }
}