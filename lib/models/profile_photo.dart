import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

/// A small profile image kept on the user's Firestore profile.
class ProfilePhoto {
  const ProfilePhoto({required this.bytes, required this.contentType});

  static const maxBytes = 500 * 1024;

  final Uint8List bytes;
  final String contentType;

  String get base64 => base64Encode(bytes);

  static Future<ProfilePhoto?> pick() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return null;

    final file = result.files.single;
    final bytes = file.bytes;
    if (bytes == null) {
      throw StateError('Could not read that image. Please choose it again.');
    }
    if (bytes.length > maxBytes) {
      throw StateError('Choose an image smaller than 500 KB.');
    }

    final contentType = switch (file.extension?.toLowerCase()) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => 'image/jpeg',
    };
    return ProfilePhoto(bytes: bytes, contentType: contentType);
  }
}
