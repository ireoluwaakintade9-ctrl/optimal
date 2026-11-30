import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';

UploadTask startClassMediaUpload(
  Reference reference,
  PlatformFile file,
  SettableMetadata metadata,
) {
  final filePath = file.path;
  if (filePath == null) {
    throw StateError('The selected file could not be opened. Please select it again.');
  }
  return reference.putFile(File(filePath), metadata);
}
