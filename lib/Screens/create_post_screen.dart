import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/api_service.dart';

class CreatePostScreen extends StatefulWidget {
  final String currentUserId;

  const CreatePostScreen({
    super.key,
    required this.currentUserId,
  });

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final ImagePicker _imagePicker = ImagePicker();
  final TextEditingController _captionController = TextEditingController();
  final ApiService _apiService = ApiService();

  XFile? _selectedMediaFile;
  Uint8List? _selectedImageBytes;

  String? _mediaType;
  bool _isUploading = false;

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final pickedImage = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );

    if (pickedImage == null) return;

    final bytes = await pickedImage.readAsBytes();

    if (!mounted) return;

    setState(() {
      _selectedMediaFile = pickedImage;
      _selectedImageBytes = bytes;
      _mediaType = 'image';
    });
  }

  Future<void> _pickVideo() async {
    final pickedVideo = await _imagePicker.pickVideo(
      source: ImageSource.gallery,
    );

    if (pickedVideo == null) return;

    if (!mounted) return;

    setState(() {
      _selectedMediaFile = pickedVideo;
      _selectedImageBytes = null;
      _mediaType = 'video';
    });
  }

  Future<void> _uploadPost() async {
    final mediaFile = _selectedMediaFile;
    final mediaType = _mediaType;

    if (mediaFile == null || mediaType == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select an image or video first.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() => _isUploading = true);

    final response = await _apiService.uploadPost(
      userId: widget.currentUserId,
      mediaFile: mediaFile,
      mediaType: mediaType,
      caption: _captionController.text.trim(),
    );

    if (!mounted) return;

    setState(() => _isUploading = false);

    if (response['success'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            mediaType == 'video'
                ? 'Video uploaded successfully!'
                : 'Image uploaded successfully!',
          ),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(response['error'] ?? 'Post upload failed'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  void _clearSelectedMedia() {
    setState(() {
      _selectedMediaFile = null;
      _selectedImageBytes = null;
      _mediaType = null;
    });
  }

  Widget _buildMediaPreview(bool isDark, Color secondaryColor) {
    if (_selectedMediaFile == null || _mediaType == null) {
      return Container(
        height: 280,
        width: double.infinity,
        decoration: BoxDecoration(
          color: isDark ? Colors.grey[900] : Colors.grey[200],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isDark ? Colors.white12 : Colors.black12,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.perm_media_outlined,
              size: 60,
              color: secondaryColor,
            ),
            const SizedBox(height: 10),
            Text(
              'Select image or video from gallery',
              style: TextStyle(color: secondaryColor),
            ),
          ],
        ),
      );
    }

    if (_mediaType == 'image' && _selectedImageBytes != null) {
      return Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.memory(
              _selectedImageBytes!,
              height: 330,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: CircleAvatar(
              backgroundColor: Colors.black54,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: _clearSelectedMedia,
              ),
            ),
          ),
        ],
      );
    }

    return Stack(
      children: [
        Container(
          height: 280,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.black,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.play_circle_fill,
                size: 80,
                color: Colors.white,
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Text(
                  _selectedMediaFile?.name ?? 'Selected video',
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Video preview will play after upload',
                style: TextStyle(color: Colors.white54, fontSize: 12),
              ),
            ],
          ),
        ),
        Positioned(
          top: 8,
          right: 8,
          child: CircleAvatar(
            backgroundColor: Colors.white24,
            child: IconButton(
              icon: const Icon(Icons.close, color: Colors.white),
              onPressed: _clearSelectedMedia,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPickButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required Color primaryColor,
  }) {
    return Expanded(
      child: OutlinedButton.icon(
        onPressed: _isUploading ? null : onTap,
        icon: Icon(icon, color: primaryColor),
        label: Text(
          label,
          style: TextStyle(color: primaryColor),
        ),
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
        title: Text(
          'Create Post',
          style: TextStyle(
            color: primaryColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          TextButton(
            onPressed: _isUploading ? null : _uploadPost,
            child: _isUploading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text(
                    'Share',
                    style: TextStyle(
                      color: Colors.blue,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildMediaPreview(isDark, secondaryColor),
            const SizedBox(height: 16),
            Row(
              children: [
                _buildPickButton(
                  icon: Icons.image_outlined,
                  label: 'Image',
                  onTap: _pickImage,
                  primaryColor: primaryColor,
                ),
                const SizedBox(width: 10),
                _buildPickButton(
                  icon: Icons.video_library_outlined,
                  label: 'Video',
                  onTap: _pickVideo,
                  primaryColor: primaryColor,
                ),
              ],
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _captionController,
              enabled: !_isUploading,
              style: TextStyle(color: primaryColor),
              maxLines: 4,
              decoration: InputDecoration(
                labelText: 'Caption',
                hintText: 'Write a caption...',
                labelStyle: TextStyle(color: secondaryColor),
                hintStyle: TextStyle(color: secondaryColor),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: _isUploading ? null : _uploadPost,
                icon: _isUploading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.cloud_upload),
                label: Text(_isUploading ? 'Uploading...' : 'Upload Post'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Images and videos will appear on Home and your Profile. Videos will also appear in Reels.',
              style: TextStyle(color: secondaryColor),
            ),
          ],
        ),
      ),
    );
  }
}