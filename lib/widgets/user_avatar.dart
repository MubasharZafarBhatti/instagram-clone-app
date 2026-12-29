import 'package:flutter/material.dart';

import '../services/api_service.dart';

class UserAvatar extends StatelessWidget {
  final dynamic user;
  final double radius;
  final Color? backgroundColor;
  final Color? iconColor;

  const UserAvatar({
    super.key,
    required this.user,
    this.radius = 22,
    this.backgroundColor,
    this.iconColor,
  });

  Map<String, dynamic> _mapFrom(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    return {};
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final userMap = _mapFrom(user);
    final profileImageUrl = (userMap['profileImageUrl'] ?? '').toString();

    final bgColor =
        backgroundColor ?? (isDark ? Colors.grey[800] : Colors.grey[300]);

    final personIconColor =
        iconColor ?? (isDark ? Colors.white60 : Colors.black54);

    if (profileImageUrl.isNotEmpty) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: bgColor,
        backgroundImage: NetworkImage(
          ApiService.fullMediaUrl(profileImageUrl),
        ),
      );
    }

    return CircleAvatar(
      radius: radius,
      backgroundColor: bgColor,
      child: Icon(
        Icons.person,
        color: personIconColor,
        size: radius,
      ),
    );
  }
}