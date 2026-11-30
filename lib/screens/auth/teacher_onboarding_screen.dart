import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../models/profile_photo.dart';
import '../../widgets/profile_photo_avatar.dart';
import '../root_shell.dart';

class TeacherOnboardingScreen extends StatefulWidget {
  final String name;
  final String email;
  final String phone;
  final ProfilePhoto? profilePhoto;

  const TeacherOnboardingScreen({
    super.key,
    required this.name,
    required this.email,
    required this.phone,
    this.profilePhoto,
  });

  @override
  State<TeacherOnboardingScreen> createState() =>
      _TeacherOnboardingScreenState();
}

class _TeacherOnboardingScreenState extends State<TeacherOnboardingScreen> {
  final _formKey = GlobalKey<FormState>();

  final _addressController = TextEditingController();
  final _institutionController = TextEditingController();
  final _experienceController = TextEditingController();

  String? _nationality;
  String? _sex;
  String? _language;
  String? _specialization;
  String? _educationLevel;
  bool _saving = false;
  ProfilePhoto? _profilePhoto;

  @override
  void initState() {
    super.initState();
    _profilePhoto = widget.profilePhoto;
  }

  Future<void> _chooseProfilePhoto() async {
    try {
      final photo = await ProfilePhoto.pick();
      if (!mounted || photo == null) return;
      setState(() => _profilePhoto = photo);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString().replaceFirst('Bad state: ', ''))),
      );
    }
  }

  final List<String> _nationalities = [
    'Nigeria',
    'Ghana',
    'Kenya',
    'South Africa',
    'United States',
    'United Kingdom',
    'Other',
  ];

  final List<String> _languages = [
    'English',
    'Yoruba',
    'Igbo',
    'Hausa',
    'French',
    'Arabic',
    'Chinese',
    'Spanish',
    'Russian',
    'Other',
  ];

  final List<String> _sexOptions = ['Male', 'Female', 'Prefer not to say'];

  final List<String> _specializations = [
    'Mathematics',
    'Physics',
    'Chemistry',
    'Biology',
    'Computer Science',
    'Engineering',
    'Languages',
    'Business',
    'Economics',
    'Arts',
    'Social Sciences',
    'Other',
  ];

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
    _addressController.dispose();
    _institutionController.dispose();
    _experienceController.dispose();
    super.dispose();
  }

  Future<void> _completeProfile() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_nationality == null ||
        _language == null ||
        _sex == null ||
        _specialization == null ||
        _educationLevel == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please complete all required selections.'),
        ),
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    setState(() => _saving = true);
    try {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'name': widget.name,
        'email': widget.email,
        'phone': widget.phone,
        'address': _addressController.text.trim(),
        'nationality': _nationality,
        'language': _language,
        'sex': _sex,
        'specialization': _specialization,
        'educationLevel': _educationLevel,
        'institution': _institutionController.text.trim(),
        'experience': _experienceController.text.trim(),
        'role': 'Teacher',
        if (_profilePhoto != null) ...{
          'profilePhotoBase64': _profilePhoto!.base64,
          'profilePhotoContentType': _profilePhoto!.contentType,
        },
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const RootShell(role: 'Teacher')),
        (route) => false,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save your profile: $error')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Teacher Profile')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Complete your teacher profile',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 8),

                const Text(
                  'Tell us about yourself and what you teach.',
                  style: TextStyle(color: Colors.grey, fontSize: 15),
                ),

                const SizedBox(height: 32),

                const Text(
                  'Account information',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 16),

                Text(
                  widget.name,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 6),

                Text(widget.email, style: const TextStyle(color: Colors.grey)),

                const SizedBox(height: 6),

                Text(widget.phone, style: const TextStyle(color: Colors.grey)),

                const SizedBox(height: 28),

                const Text(
                  'Profile picture',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 12),

                Center(
                  child: Column(
                    children: [
                      ProfilePhotoAvatar(
                        radius: 45,
                        photoBase64: _profilePhoto?.base64,
                      ),

                      const SizedBox(height: 8),

                      TextButton.icon(
                        onPressed: _chooseProfilePhoto,
                        icon: const Icon(Icons.camera_alt_outlined),
                        label: Text(
                          _profilePhoto == null
                              ? 'Add profile picture'
                              : 'Change profile picture',
                        ),
                      ),

                      const Text(
                        'Optional',
                        style: TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                const Text(
                  'Personal information',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 16),

                TextFormField(
                  controller: _addressController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Address',
                    hintText: 'Enter your address',
                    prefixIcon: Icon(Icons.location_on_outlined),
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter your address';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                DropdownButtonFormField<String>(
                  initialValue: _nationality,
                  decoration: const InputDecoration(
                    labelText: 'Nationality',
                    prefixIcon: Icon(Icons.public),
                    border: OutlineInputBorder(),
                  ),
                  items: _nationalities.map((nationality) {
                    return DropdownMenuItem(
                      value: nationality,
                      child: Text(nationality),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _nationality = value;
                    });
                  },
                ),

                const SizedBox(height: 16),

                DropdownButtonFormField<String>(
                  initialValue: _language,
                  decoration: const InputDecoration(
                    labelText: 'Primary teaching language',
                    prefixIcon: Icon(Icons.language),
                    border: OutlineInputBorder(),
                  ),
                  items: _languages.map((language) {
                    return DropdownMenuItem(
                      value: language,
                      child: Text(language),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _language = value;
                    });
                  },
                ),

                const SizedBox(height: 16),

                DropdownButtonFormField<String>(
                  initialValue: _sex,
                  decoration: const InputDecoration(
                    labelText: 'Sex',
                    prefixIcon: Icon(Icons.person_outline),
                    border: OutlineInputBorder(),
                  ),
                  items: _sexOptions.map((sex) {
                    return DropdownMenuItem(value: sex, child: Text(sex));
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _sex = value;
                    });
                  },
                ),

                const SizedBox(height: 32),

                const Text(
                  'Teaching information',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 16),

                DropdownButtonFormField<String>(
                  initialValue: _specialization,
                  decoration: const InputDecoration(
                    labelText: 'Area of specialization',
                    prefixIcon: Icon(Icons.workspace_premium_outlined),
                    border: OutlineInputBorder(),
                  ),
                  items: _specializations.map((specialization) {
                    return DropdownMenuItem(
                      value: specialization,
                      child: Text(specialization),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _specialization = value;
                    });
                  },
                ),

                const SizedBox(height: 16),

                DropdownButtonFormField<String>(
                  initialValue: _educationLevel,
                  decoration: const InputDecoration(
                    labelText: 'Education level taught',
                    prefixIcon: Icon(Icons.school_outlined),
                    border: OutlineInputBorder(),
                  ),
                  items: _educationLevels.map((level) {
                    return DropdownMenuItem(value: level, child: Text(level));
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _educationLevel = value;
                    });
                  },
                ),

                const SizedBox(height: 16),

                TextFormField(
                  controller: _institutionController,
                  decoration: const InputDecoration(
                    labelText: 'Institution / Organization',
                    hintText: 'Where do you teach?',
                    prefixIcon: Icon(Icons.account_balance_outlined),
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter your institution';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                TextFormField(
                  controller: _experienceController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Teaching experience',
                    hintText: 'Years of teaching experience',
                    prefixIcon: Icon(Icons.history_edu_outlined),
                    suffixText: 'years',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter your teaching experience';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 32),

                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _completeProfile,
                    child: const Text(
                      'Complete Teacher Profile',
                      style: TextStyle(fontSize: 16),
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
}
