import 'dart:convert';

import 'package:flutter/material.dart';

class ProfilePhotoAvatar extends StatelessWidget {
  const ProfilePhotoAvatar({
    super.key,
    required this.radius,
    this.photoBase64,
    this.backgroundColor,
    this.iconColor,
  });

  final double radius;
  final String? photoBase64;
  final Color? backgroundColor;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final value = photoBase64;
    if (value != null && value.isNotEmpty) {
      try {
        return CircleAvatar(
          radius: radius,
          backgroundColor: backgroundColor,
          backgroundImage: MemoryImage(base64Decode(value)),
        );
      } on FormatException {
        // Show the default avatar for old or invalid stored image data.
      }
    }

    return CircleAvatar(
      radius: radius,
      backgroundColor: backgroundColor,
      child: Icon(Icons.person_outline, size: radius, color: iconColor),
    );
  }
}
