import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../services/class_media_upload.dart';
import '../../services/class_service.dart';

class CreateClassScreen extends StatefulWidget {
  const CreateClassScreen({super.key});

  @override
  State<CreateClassScreen> createState() => _CreateClassScreenState();
}

class _CreateClassScreenState extends State<CreateClassScreen> {
  static const int _maxVideoBytes = 200 * 1024 * 1024;
  static const int _maxThumbnailBytes = 5 * 1024 * 1024;
  static const int _maxMaterialBytes = 25 * 1024 * 1024;
  static const int _maxMaterials = 10;

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _subjectController = TextEditingController();
  final _courseController = TextEditingController();
  final _topicController = TextEditingController();

  String? _educationLevel;
  PlatformFile? _videoFile;
  PlatformFile? _thumbnailFile;
  List<PlatformFile> _materialFiles = [];
  bool _publishing = false;
  String _uploadStatus = '';
  double? _uploadProgress;

  final List<String> _educationLevels = [
    'Primary',
    'Secondary',
    'College',
    'University',
    'Postgraduate',
    'PhD',
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _subjectController.dispose();
    _courseController.dispose();
    _topicController.dispose();
    super.dispose();
  }

  Future<void> _pickVideo() async {
    if (_publishing) return;
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['mp4', 'mov', 'm4v', 'webm'],
        allowMultiple: false,
        withData: kIsWeb,
      );
      if (!mounted || result == null || result.files.isEmpty) return;

      final file = result.files.single;
      if (file.size > _maxVideoBytes) {
        _showMessage('Choose a video smaller than 200 MB.');
        return;
      }
      setState(() => _videoFile = file);
    } catch (error) {
      if (mounted) _showMessage('Could not select that video: $error');
    }
  }

  Future<void> _pickThumbnail() async {
    if (_publishing) return;
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'],
        allowMultiple: false,
        withData: kIsWeb,
      );
      if (!mounted || result == null || result.files.isEmpty) return;

      final file = result.files.single;
      if (file.size > _maxThumbnailBytes) {
        _showMessage('Choose a thumbnail smaller than 5 MB.');
        return;
      }
      setState(() => _thumbnailFile = file);
    } catch (error) {
      if (mounted) _showMessage('Could not select that image: $error');
    }
  }

  Future<void> _pickMaterials() async {
    if (_publishing) return;
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: [
          'pdf',
          'doc',
          'docx',
          'ppt',
          'pptx',
          'xls',
          'xlsx',
          'txt',
        ],
        allowMultiple: true,
        withData: kIsWeb,
      );
      if (!mounted || result == null) return;

      final combined = <PlatformFile>[..._materialFiles, ...result.files];
      if (combined.length > _maxMaterials) {
        _showMessage('Add no more than $_maxMaterials documents to one class.');
        return;
      }
      final tooLarge = combined.firstWhere(
        (file) => file.size > _maxMaterialBytes,
        orElse: () => PlatformFile(name: '', size: 0),
      );
      if (tooLarge.name.isNotEmpty) {
        _showMessage('Each document must be 25 MB or smaller.');
        return;
      }
      setState(() => _materialFiles = combined);
    } catch (error) {
      if (mounted) _showMessage('Could not select those documents: $error');
    }
  }

  Future<void> _publishClass() async {
    if (!_formKey.currentState!.validate()) return;

    if (_educationLevel == null) {
      _showMessage('Please select the education level.');
      return;
    }

    setState(() {
      _publishing = true;
      _uploadStatus = 'Saving class details…';
      _uploadProgress = null;
    });

    final classService = ClassService();
    ClassMediaUploadService? mediaService;
    String? classId;
    String? recordingPath;
    String? thumbnailPath;
    final uploadedMaterials = <Map<String, dynamic>>[];
    final uploadedPaths = <String>[];

    try {
      classId = await classService.createClassDraft(
        title: _titleController.text,
        description: _descriptionController.text,
        educationLevel: _educationLevel!,
        subject: _subjectController.text,
        course: _courseController.text,
        topic: _topicController.text,
      );

      if (_videoFile != null ||
          _thumbnailFile != null ||
          _materialFiles.isNotEmpty) {
        mediaService = ClassMediaUploadService();
      }

      if (_videoFile case final video?) {
        _setUploadStatus('Uploading recorded class…');
        recordingPath = await mediaService!.uploadRecording(
          classId: classId,
          file: video,
          onProgress: _updateProgress,
        );
        uploadedPaths.add(recordingPath);
      }

      if (_thumbnailFile case final thumbnail?) {
        _setUploadStatus('Uploading class thumbnail…');
        thumbnailPath = await mediaService!.uploadThumbnail(
          classId: classId,
          file: thumbnail,
          onProgress: _updateProgress,
        );
        uploadedPaths.add(thumbnailPath);
      }

      for (final material in _materialFiles) {
        _setUploadStatus('Uploading ${material.name}…');
        final uploaded = await mediaService!.uploadMaterial(
          classId: classId,
          file: material,
          onProgress: _updateProgress,
        );
        uploadedMaterials.add(uploaded);
        uploadedPaths.add(uploaded['path'] as String);
      }

      _setUploadStatus('Publishing class…');
      await classService.publishClass(
        classId,
        recordingPath: recordingPath,
        thumbnailPath: thumbnailPath,
        materials: uploadedMaterials,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your class is now published.')),
      );
      Navigator.pop(context, true);
    } catch (error) {
      if (classId != null) {
        if (mediaService != null && uploadedPaths.isNotEmpty) {
          try {
            await mediaService.deleteFiles(uploadedPaths);
          } catch (_) {
            // Leave failed cleanup visible for later Storage maintenance.
          }
        }
        try {
          await classService.deleteClassDraft(classId);
        } catch (_) {
          // Keep the original upload/publish error for the teacher.
        }
      }
      if (mounted) _showMessage('Could not publish class: $error');
    } finally {
      if (mounted) {
        setState(() {
          _publishing = false;
          _uploadStatus = '';
          _uploadProgress = null;
        });
      }
    }
  }

  void _setUploadStatus(String status) {
    if (!mounted) return;
    setState(() {
      _uploadStatus = status;
      _uploadProgress = null;
    });
  }

  void _updateProgress(double progress) {
    if (!mounted) return;
    setState(() => _uploadProgress = progress.clamp(0, 1).toDouble());
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  String _fileSize(int bytes) {
    if (bytes < 1024 * 1024) return '${(bytes / 1024).ceil()} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create Class')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Create a new class',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Create a lesson that students can discover and learn from.',
                  style: TextStyle(fontSize: 15, color: Colors.grey),
                ),
                const SizedBox(height: 30),
                const Text(
                  'Class information',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    labelText: 'Class title',
                    hintText: 'e.g. Introduction to Algorithms',
                    prefixIcon: Icon(Icons.title),
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Please enter a class title'
                      : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Class description',
                    hintText: 'Tell students what they will learn...',
                    prefixIcon: Icon(Icons.description_outlined),
                    border: OutlineInputBorder(),
                    alignLabelWithHint: true,
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Please enter a class description'
                      : null,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _educationLevel,
                  decoration: const InputDecoration(
                    labelText: 'Education level',
                    prefixIcon: Icon(Icons.school_outlined),
                    border: OutlineInputBorder(),
                  ),
                  items: _educationLevels
                      .map(
                        (level) =>
                            DropdownMenuItem(value: level, child: Text(level)),
                      )
                      .toList(),
                  onChanged: _publishing
                      ? null
                      : (value) => setState(() => _educationLevel = value),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _subjectController,
                  decoration: const InputDecoration(
                    labelText: 'Subject',
                    hintText: 'e.g. Computer Science',
                    prefixIcon: Icon(Icons.menu_book_outlined),
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Please enter the subject'
                      : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _courseController,
                  decoration: const InputDecoration(
                    labelText: 'Course / Programme',
                    hintText: 'e.g. CSC 201 or Computer Science',
                    prefixIcon: Icon(Icons.library_books_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _topicController,
                  decoration: const InputDecoration(
                    labelText: 'Topic',
                    hintText: 'e.g. Sorting Algorithms',
                    prefixIcon: Icon(Icons.topic_outlined),
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Please enter the topic'
                      : null,
                ),
                const SizedBox(height: 30),
                const Text(
                  'Class media',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                _mediaCard(
                  icon: Icons.video_library_outlined,
                  title: 'Add your recorded class',
                  description:
                      'Choose an MP4, MOV, M4V, or WebM video up to 200 MB. '
                      'Firebase Storage must be enabled before it can upload.',
                  buttonLabel: _videoFile == null
                      ? 'Choose Video'
                      : 'Change Video',
                  file: _videoFile,
                  onPressed: _pickVideo,
                  buttonIcon: Icons.video_file_outlined,
                ),
                const SizedBox(height: 20),
                _mediaCard(
                  icon: Icons.image_outlined,
                  title: 'Class thumbnail',
                  description: 'Choose a JPG, PNG, or WebP image up to 5 MB.',
                  buttonLabel: _thumbnailFile == null
                      ? 'Choose Thumbnail'
                      : 'Change Thumbnail',
                  file: _thumbnailFile,
                  onPressed: _pickThumbnail,
                  buttonIcon: Icons.add_photo_alternate_outlined,
                ),
                const SizedBox(height: 20),
                _materialsCard(),
                if (_publishing) ...[
                  const SizedBox(height: 20),
                  Text(_uploadStatus),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(value: _uploadProgress),
                ],
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton.icon(
                    onPressed: _publishing ? null : _publishClass,
                    icon: const Icon(Icons.publish_outlined),
                    label: Text(
                      _publishing ? 'Please wait…' : 'Publish Class',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _mediaCard({
    required IconData icon,
    required String title,
    required String description,
    required String buttonLabel,
    required PlatformFile? file,
    required VoidCallback onPressed,
    required IconData buttonIcon,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outline),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(icon, size: 48, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            description,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.grey, fontSize: 13),
          ),
          if (file != null) ...[
            const SizedBox(height: 10),
            Text(
              '${file.name} • ${_fileSize(file.size)}',
              textAlign: TextAlign.center,
              style: TextStyle(color: Theme.of(context).colorScheme.primary),
            ),
          ],
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _publishing ? null : onPressed,
            icon: Icon(buttonIcon),
            label: Text(buttonLabel),
          ),
        ],
      ),
    );
  }

  Widget _materialsCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outline),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.menu_book_outlined),
              SizedBox(width: 10),
              Text(
                'Lecture materials and class notes',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Attach up to 10 PDFs or documents. Students can open them from class details. '
            'Each file can be up to 25 MB.',
            style: TextStyle(color: Colors.grey, fontSize: 13),
          ),
          if (_materialFiles.isNotEmpty) ...[
            const SizedBox(height: 12),
            ..._materialFiles.asMap().entries.map((entry) {
              final index = entry.key;
              final file = entry.value;
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.description_outlined),
                title: Text(
                  file.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(_fileSize(file.size)),
                trailing: IconButton(
                  tooltip: 'Remove ${file.name}',
                  onPressed: _publishing
                      ? null
                      : () => setState(() => _materialFiles.removeAt(index)),
                  icon: const Icon(Icons.close),
                ),
              );
            }),
          ],
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _publishing || _materialFiles.length >= _maxMaterials
                ? null
                : _pickMaterials,
            icon: const Icon(Icons.attach_file),
            label: Text(_materialFiles.isEmpty ? 'Add materials' : 'Add more'),
          ),
        ],
      ),
    );
  }
}
