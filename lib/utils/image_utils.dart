import 'dart:convert';
import 'package:flutter/material.dart';

class ImageUtils {
  static ImageProvider? getImageProvider(String? data) {
    if (data == null || data.isEmpty) return null;
    if (data.startsWith('http')) return NetworkImage(data);
    try {
      final cleanData = data.contains(',') ? data.split(',').last : data;
      return MemoryImage(base64Decode(cleanData));
    } catch (e) {
      return null;
    }
  }

  static Widget getAvatarImage(String? data, {double? radius, IconData defaultIcon = Icons.person, Color iconColor = Colors.white}) {
    final provider = getImageProvider(data);
    return CircleAvatar(
      radius: radius,
      backgroundColor: Colors.grey[300],
      backgroundImage: provider,
      child: provider == null ? Icon(defaultIcon, color: iconColor) : null,
    );
  }
}
