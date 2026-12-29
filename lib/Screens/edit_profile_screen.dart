import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/api_service.dart';

class EditProfileScreen extends StatefulWidget {
  final Map<String, dynamic> userData;
  final String currentUserId;

  const EditProfileScreen({
    super.key,
    required this.userData,
    required this.currentUserId,
  });

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final ApiService _apiService = ApiService();

  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _bioController = TextEditingController();

  final ImagePicker _imagePicker = ImagePicker();

  bool _isLoading = false;

  XFile? _selectedProfileImage;
  Uint8List? _selectedProfileImageBytes;

  @override
  void initState() {
    super.initState();

    _usernameController.text = widget.userData['username'] ?? '';
    _bioController.text = widget.userData['bio'] ?? '';
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  String _fullImageUrl(String imageUrl) {
    return ApiService.fullMediaUrl(imageUrl);
  }

  Future<void> _pickProfileImage() async {
    final pickedImage = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );

    if (pickedImage == null) return;

    final bytes = await pickedImage.readAsBytes();

    if (!mounted) return;

    setState(() {
      _selectedProfileImage = pickedImage;
      _selectedProfileImageBytes = bytes;
    });
  }

  Future<void> _saveProfileChanges() async {
    final username = _usernameController.text.trim();
    final bio = _bioController.text.trim();

    if (username.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Username cannot be empty'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    final response = await _apiService.updateProfile(
      widget.currentUserId,
      username,
      bio,
      profileImage: _selectedProfileImage,
    );

    if (!mounted) return;

    setState(() => _isLoading = false);

    if (response['success'] == true && response['user'] != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile updated successfully!'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context, response['user']);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(response['error'] ?? 'Update failed'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  Widget _buildProfileImage(Color secondaryColor) {
    final profileImageUrl =
        (widget.userData['profileImageUrl'] ?? '').toString();

    if (_selectedProfileImageBytes != null) {
      return ClipOval(
        child: Image.memory(
          _selectedProfileImageBytes!,
          width: 110,
          height: 110,
          fit: BoxFit.cover,
        ),
      );
    }

    if (profileImageUrl.isNotEmpty) {
      return ClipOval(
        child: Image.network(
          _fullImageUrl(profileImageUrl),
          width: 110,
          height: 110,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return Icon(
              Icons.person,
              size: 60,
              color: secondaryColor,
            );
          },
        ),
      );
    }

    return Icon(
      Icons.person,
      size: 60,
      color: secondaryColor,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final primaryColor = isDark ? Colors.white : Colors.black;
    final secondaryColor = isDark ? Colors.white60 : Colors.black54;
    final avatarBg = isDark ? Colors.grey[800] : Colors.grey[300];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Edit Profile',
          style: TextStyle(color: primaryColor),
        ),
        actions: [
          _isLoading
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16.0),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                )
              : IconButton(
                  icon: const Icon(Icons.check, color: Colors.blue),
                  onPressed: _saveProfileChanges,
                ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Center(
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 55,
                    backgroundColor: avatarBg,
                    child: _buildProfileImage(secondaryColor),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: _isLoading ? null : _pickProfileImage,
                    child: const Text(
                      'Change profile photo',
                      style: TextStyle(
                        color: Colors.blue,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 25),
            TextFormField(
              controller: _usernameController,
              enabled: !_isLoading,
              style: TextStyle(color: primaryColor),
              decoration: InputDecoration(
                labelText: 'Username',
                hintText: 'Change account identifier',
                labelStyle: TextStyle(color: secondaryColor),
                hintStyle: TextStyle(color: secondaryColor),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 15),
            TextFormField(
              controller: _bioController,
              enabled: !_isLoading,
              style: TextStyle(color: primaryColor),
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'Bio',
                hintText: 'Tell others about yourself...',
                labelStyle: TextStyle(color: secondaryColor),
                hintStyle: TextStyle(color: secondaryColor),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 25),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _saveProfileChanges,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text(
                        'Save Profile',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}