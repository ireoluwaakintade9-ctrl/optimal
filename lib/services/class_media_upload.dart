import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';

import 'class_media_upload_io.dart'
    if (dart.library.js_interop) 'class_media_upload_web.dart' as platform;

class ClassMediaUploadService {
  ClassMediaUploadService({FirebaseStorage? storage})
    : _storage = storage ?? FirebaseStorage.instance;

  final FirebaseStorage _storage;

  Future<String> uploadRecording({
    required String classId,
    required PlatformFile file,
    void Function(double progress)? onProgress,
  }) =>
      _upload(
        path: 'classes/$classId/recording/${_objectName(file, 'mp4')}',
        file: file,
        contentType: _videoContentType(file.extension),
        onProgress: onProgress,
      );

  Future<String> uploadThumbnail({
    required String classId,
    required PlatformFile file,
    void Function(double progress)? onProgress,
  }) =>
      _upload(
        path: 'classes/$classId/thumbnail/${_objectName(file, 'jpg')}',
        file: file,
        contentType: _imageContentType(file.extension),
        onProgress: onProgress,
      );

  Future<Map<String, dynamic>> uploadMaterial({
    required String classId,
    required PlatformFile file,
    void Function(double progress)? onProgress,
  }) async {
    final contentType = _documentContentType(file.extension);
    final path =
        'classes/$classId/materials/${_objectName(file, 'bin')}';
    final uploadedPath = await _upload(
      path: path,
      file: file,
      contentType: contentType,
      onProgress: onProgress,
    );
    return {
      'name': file.name,
      'path': uploadedPath,
      'contentType': contentType,
      'size': file.size,
    };
  }

  Future<void> deleteFiles(Iterable<String> paths) async {
    for (final path in paths) {
      await _storage.ref(path).delete();
    }
  }

  Future<String> _upload({
    required String path,
    required PlatformFile file,
    required String contentType,
    void Function(double progress)? onProgress,
  }) async {
    final reference = _storage.ref(path);
    final task = platform.startClassMediaUpload(
      reference,
      file,
      SettableMetadata(contentType: contentType),
    );
    final progressListener = task.snapshotEvents.listen((snapshot) {
      final total = snapshot.totalBytes;
      if (total > 0) onProgress?.call(snapshot.bytesTransferred / total);
    }, onError: (Object _, StackTrace __) {});

    try {
      await task;
      return reference.fullPath;
    } finally {
      await progressListener.cancel();
    }
  }

  String _objectName(PlatformFile file, String fallbackExtension) {
    final extension = file.extension?.toLowerCase();
    final safeExtension = extension != null &&
            RegExp(r'^[a-z0-9]{1,8}$').hasMatch(extension)
        ? extension
        : fallbackExtension;
    return '${DateTime.now().microsecondsSinceEpoch}.$safeExtension';
  }

  String _videoContentType(String? extension) => switch (
    extension?.toLowerCase()
  ) {
    'webm' => 'video/webm',
    'mov' => 'video/quicktime',
    'm4v' => 'video/x-m4v',
    _ => 'video/mp4',
  };

  String _imageContentType(String? extension) => switch (
    extension?.toLowerCase()
  ) {
    'png' => 'image/png',
    'webp' => 'image/webp',
    _ => 'image/jpeg',
  };

  String _documentContentType(String? extension) => switch (
    extension?.toLowerCase()
  ) {
    'pdf' => 'application/pdf',
    'doc' => 'application/msword',
    'docx' =>
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'ppt' => 'application/vnd.ms-powerpoint',
    'pptx' =>
      'application/vnd.openxmlformats-officedocument.presentationml.presentation',
    'xls' => 'application/vnd.ms-excel',
    'xlsx' =>
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    'txt' => 'text/plain',
    _ => 'application/octet-stream',
  };
}
