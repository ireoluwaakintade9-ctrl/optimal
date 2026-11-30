import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../models/profile_photo.dart';
import '../../models/user_profile.dart';
import '../../widgets/profile_photo_avatar.dart';

class StudentOnboardingScreen extends StatefulWidget {
  final String name;
  final String email;
  final String phone;
  final ProfilePhoto? profilePhoto;

  const StudentOnboardingScreen({
    super.key,
    required this.name,
    required this.email,
    required this.phone,
    this.profilePhoto,
  });
  @override
  State<StudentOnboardingScreen> createState() =>
      _StudentOnboardingScreenState();
}

class _ProfileSectionTitle extends StatelessWidget {
  const _ProfileSectionTitle({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 20, color: const Color(0xFF75E8F2)),
      const SizedBox(width: 8),
      Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w800,
        ),
      ),
    ],
  );
}

class _AccountLine extends StatelessWidget {
  const _AccountLine({required this.icon, required this.value});

  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 16, color: Colors.white60),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Colors.white70,
          ),
        ),
      ),
    ],
  );
}

class _StudentOnboardingScreenState extends State<StudentOnboardingScreen> {
  final _formKey = GlobalKey<FormState>();

  final _addressController = TextEditingController();
  final _institutionController = TextEditingController();
  final _fieldController = TextEditingController();

  String? _nationality;
  String? _sex;
  String? _educationLevel;
  String? _language;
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
    'Other',
  ];

  final List<String> _sexOptions = ['Male', 'Female', 'Prefer not to say'];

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
    _fieldController.dispose();
    super.dispose();
  }

  bool get _needsFieldOfStudy {
    return _educationLevel == 'University' ||
        _educationLevel == 'Postgraduate' ||
        _educationLevel == 'PhD';
  }

  Future<void> _completeProfile() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_nationality == null ||
        _language == null ||
        _sex == null ||
        _educationLevel == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please complete all required selections.'),
        ),
      );
      return;
    }

    final userProfile = UserProfile(
      name: widget.name,
      email: widget.email,
      phone: widget.phone,
      address: _addressController.text.trim(),
      nationality: _nationality!,
      language: _language!,
      sex: _sex!,
      educationLevel: _educationLevel!,
      institution: _institutionController.text.trim(),
      fieldOfStudy: _needsFieldOfStudy ? _fieldController.text.trim() : null,
      role: 'Student',
    );

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    setState(() => _saving = true);
    try {
      // Verification can complete just before onboarding while the cached
      // Firebase ID token still carries the old email_verified claim.
      await user.reload();
      final refreshedUser = FirebaseAuth.instance.currentUser;
      if (refreshedUser == null || !refreshedUser.emailVerified) {
        throw StateError('Please verify your email before saving your profile.');
      }
      await refreshedUser.getIdToken(true);

      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'name': userProfile.name,
        'email': userProfile.email,
        'phone': userProfile.phone,
        'address': userProfile.address,
        'nationality': userProfile.nationality,
        'language': userProfile.language,
        'sex': userProfile.sex,
        'educationLevel': userProfile.educationLevel,
        'institution': userProfile.institution,
        'fieldOfStudy': userProfile.fieldOfStudy,
        'role': userProfile.role,
        if (_profilePhoto != null) ...{
          'profilePhotoBase64': _profilePhoto!.base64,
          'profilePhotoContentType': _profilePhoto!.contentType,
        },
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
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
      appBar: AppBar(title: const Text('Set up your student profile')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF241B50), Color(0xFF102E4A)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'STUDENT · PROFILE SETUP',
                        style: TextStyle(
                          color: Color(0xFF75E8F2),
                          fontSize: 11,
                          letterSpacing: .65,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Let’s personalize\nyour learning space.',
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          height: 1.08,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'These details help OPTIMAL shape your learning experience.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 32),

                _ProfileSectionTitle(
                  icon: Icons.person_outline_rounded,
                  title: 'Account information',
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: const Color(0xFF19162E),
                    borderRadius: BorderRadius.circular(17),
                    border: Border.all(color: Colors.white.withValues(alpha: .08)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.name, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 7),
                      _AccountLine(icon: Icons.mail_outline_rounded, value: widget.email),
                      if (widget.phone.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        _AccountLine(icon: Icons.phone_outlined, value: widget.phone),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                // KEEP YOUR EXISTING PROFILE PICTURE SECTION BELOW THIS
                const _ProfileSectionTitle(
                  icon: Icons.account_circle_outlined,
                  title: 'Profile picture',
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

                const _ProfileSectionTitle(
                  icon: Icons.badge_outlined,
                  title: 'Personal information',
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
                  value: _nationality,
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
                  value: _language,
                  decoration: const InputDecoration(
                    labelText: 'Primary language',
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
                  value: _sex,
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

                const _ProfileSectionTitle(
                  icon: Icons.school_outlined,
                  title: 'Academic information',
                ),

                const SizedBox(height: 16),

                DropdownButtonFormField<String>(
                  value: _educationLevel,
                  decoration: const InputDecoration(
                    labelText: 'Education level',
                    prefixIcon: Icon(Icons.school_outlined),
                    border: OutlineInputBorder(),
                  ),
                  items: _educationLevels.map((level) {
                    return DropdownMenuItem(value: level, child: Text(level));
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _educationLevel = value;

                      if (!_needsFieldOfStudy) {
                        _fieldController.clear();
                      }
                    });
                  },
                ),

                const SizedBox(height: 16),

                TextFormField(
                  controller: _institutionController,
                  decoration: const InputDecoration(
                    labelText: 'Institution',
                    hintText: 'School, college, or university',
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

                if (_needsFieldOfStudy) ...[
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _fieldController,
                    decoration: const InputDecoration(
                      labelText: 'Field / Course of study',
                      hintText: 'e.g. Computer Science',
                      prefixIcon: Icon(Icons.menu_book_outlined),
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (_needsFieldOfStudy &&
                          (value == null || value.trim().isEmpty)) {
                        return 'Please enter your field of study';
                      }
                      return null;
                    },
                  ),
                ],

                const SizedBox(height: 32),

                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _completeProfile,
                    child: const Text(
                      'Complete Profile',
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
