import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../models/profile_photo.dart';
import '../../widgets/profile_photo_avatar.dart';

class TeacherProfileScreen extends StatefulWidget {
  const TeacherProfileScreen({super.key});

  @override
  State<TeacherProfileScreen> createState() => _TeacherProfileScreenState();
}

class _TeacherProfileScreenState extends State<TeacherProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _specializationController = TextEditingController();
  final _qualificationController = TextEditingController();
  final _experienceController = TextEditingController();
  final _bioController = TextEditingController();

  String? _educationLevel;
  String? _language;
  String? _profilePhotoBase64;
  ProfilePhoto? _newProfilePhoto;
  bool _loading = true;
  bool _saving = false;

  final List<String> _educationLevels = [
    'Secondary School',
    'College',
    'University',
    'Postgraduate',
    'PhD',
  ];

  final List<String> _languages = [
    'English',
    'Yoruba',
    'French',
    'Chinese',
    'Arabic',
    'Spanish',
    'Portuguese',
    'Russian',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    try {
      final profile = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final data = profile.data() ?? const <String, dynamic>{};
      if (!mounted) return;
      setState(() {
        _nameController.text = data['name'] as String? ?? user.displayName ?? '';
        _emailController.text = data['email'] as String? ?? user.email ?? '';
        _phoneController.text = data['phone'] as String? ?? '';
        _specializationController.text = data['specialization'] as String? ?? '';
        _qualificationController.text = data['qualification'] as String? ?? '';
        _experienceController.text = data['experience'] as String? ?? '';
        _bioController.text = data['bio'] as String? ?? '';
        _educationLevel = data['educationLevel'] as String?;
        _language = data['language'] as String?;
        _profilePhotoBase64 = data['profilePhotoBase64'] as String?;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _chooseProfilePhoto() async {
    try {
      final photo = await ProfilePhoto.pick();
      if (photo != null && mounted) setState(() => _newProfilePhoto = photo);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString().replaceFirst('Bad state: ', ''))),
        );
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _specializationController.dispose();
    _qualificationController.dispose();
    _experienceController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    setState(() => _saving = true);
    try {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
        'name': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        'phone': _phoneController.text.trim(),
        'specialization': _specializationController.text.trim(),
        'qualification': _qualificationController.text.trim(),
        'experience': _experienceController.text.trim(),
        'bio': _bioController.text.trim(),
        if (_educationLevel != null) 'educationLevel': _educationLevel,
        if (_language != null) 'language': _language,
        if (_newProfilePhoto != null) ...{
          'profilePhotoBase64': _newProfilePhoto!.base64,
          'profilePhotoContentType': _newProfilePhoto!.contentType,
        },
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      setState(() {
        if (_newProfilePhoto != null) _profilePhotoBase64 = _newProfilePhoto!.base64;
        _newProfilePhoto = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Teacher profile saved.')),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save your profile: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _textField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    String? hint,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    bool required = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          prefixIcon: Icon(icon),
          border: const OutlineInputBorder(),
          alignLabelWithHint: maxLines > 1,
        ),
        validator: required
            ? (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter $label';
                }
                return null;
              }
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Teacher Profile')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Center(
                child: Column(
                  children: [
                    ProfilePhotoAvatar(
                      radius: 48,
                      photoBase64: _newProfilePhoto?.base64 ?? _profilePhotoBase64,
                      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                      iconColor: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(height: 5),
                    TextButton.icon(
                      onPressed: _chooseProfilePhoto,
                      icon: const Icon(Icons.camera_alt_outlined, size: 18),
                      label: const Text('Change profile picture'),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Your Teaching Profile',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Introduce yourself to students.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              const Text(
                'Personal Information',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),

              _textField(
                label: 'Full name',
                controller: _nameController,
                icon: Icons.person_outline,
              ),
              _textField(
                label: 'Email address',
                controller: _emailController,
                icon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
              ),
              _textField(
                label: 'Phone number',
                controller: _phoneController,
                icon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
              ),

              const SizedBox(height: 12),
              const Text(
                'Teaching Information',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),

              _textField(
                label: 'Teaching specialization',
                controller: _specializationController,
                icon: Icons.menu_book_outlined,
                hint: 'e.g. Mathematics, Computer Science',
              ),
              _textField(
                label: 'Qualifications',
                controller: _qualificationController,
                icon: Icons.school_outlined,
                hint: 'e.g. BSc Computer Science',
              ),
              _textField(
                label: 'Years of teaching experience',
                controller: _experienceController,
                icon: Icons.work_outline,
                keyboardType: TextInputType.number,
              ),

              DropdownButtonFormField<String>(
                value: _educationLevel,
                decoration: const InputDecoration(
                  labelText: 'Education level you teach',
                  prefixIcon: Icon(Icons.cast_for_education_outlined),
                  border: OutlineInputBorder(),
                ),
                items: _educationLevels.map((level) {
                  return DropdownMenuItem(value: level, child: Text(level));
                }).toList(),
                onChanged: (value) {
                  setState(() => _educationLevel = value);
                },
              ),

              const SizedBox(height: 16),

              DropdownButtonFormField<String>(
                value: _language,
                decoration: const InputDecoration(
                  labelText: 'Preferred teaching language',
                  prefixIcon: Icon(Icons.language_outlined),
                  border: OutlineInputBorder(),
                ),
                items: _languages.map((language) {
                  return DropdownMenuItem(
                    value: language,
                    child: Text(language),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() => _language = value);
                },
              ),

              const SizedBox(height: 16),

              _textField(
                label: 'About you',
                controller: _bioController,
                icon: Icons.description_outlined,
                hint: 'Tell students about your teaching approach...',
                maxLines: 4,
              ),

              const SizedBox(height: 24),

              SizedBox(
                height: 54,
                child: ElevatedButton.icon(
                  onPressed: _saving ? null : _saveProfile,
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined),
                  label: const Text(
                    'Save changes',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
