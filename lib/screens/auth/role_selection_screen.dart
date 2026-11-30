import 'package:flutter/material.dart';

import '../../models/profile_photo.dart';
import 'student_onboarding_screen.dart';
import 'teacher_onboarding_screen.dart';

class RoleSelectionScreen extends StatelessWidget {
  final String name;
  final String email;
  final String phone;
  final ProfilePhoto? profilePhoto;

  const RoleSelectionScreen({
    super.key,
    required this.name,
    required this.email,
    required this.phone,
    this.profilePhoto,
  });

  void _selectRole(BuildContext context, String role) {
    if (role == 'Student') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => StudentOnboardingScreen(
            name: name,
            email: email,
            phone: phone,
            profilePhoto: profilePhoto,
          ),
        ),
      );
      return;
    }

    if (role == 'Teacher') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => TeacherOnboardingScreen(
            name: name,
            email: email,
            phone: phone,
            profilePhoto: profilePhoto,
          ),
        ),
      );
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF090817), Color(0xFF151033), Color(0xFF090817)],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Back',
                    onPressed: () => Navigator.maybePop(context),
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Set up OPTIMAL',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      colors.primary.withValues(alpha: .18),
                      colors.secondary.withValues(alpha: .10),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: colors.primary.withValues(alpha: .18),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF6C4EFF), Color(0xFF00C8FF)],
                        ),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: const Icon(
                        Icons.waving_hand_rounded,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'ONE LAST STEP',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: const Color(0xFF75E8F2),
                        fontWeight: FontWeight.w900,
                        letterSpacing: .7,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Welcome to OPTIMAL',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -.5,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      'Choose how you’ll use the platform. You can start learning or create a classroom for your students.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'How will you use OPTIMAL?',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),

              _RoleCard(
                icon: Icons.school_outlined,
                title: 'Student',
                description: 'Learn, ask questions, attend classes, and conduct research.',
                accent: colors.primary,
                onTap: () => _selectRole(context, 'Student'),
              ),

              const SizedBox(height: 14),

              _RoleCard(
                icon: Icons.co_present_outlined,
                title: 'Teacher',
                description: 'Teach students, create classes, share lessons, and host live sessions.',
                accent: colors.secondary,
                onTap: () => _selectRole(context, 'Teacher'),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final Color accent;
  final VoidCallback onTap;

  const _RoleCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF17142D),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: .16),
                  borderRadius: BorderRadius.circular(17),
                  border: Border.all(color: accent.withValues(alpha: .32)),
                ),
                child: Icon(icon, size: 27, color: accent),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Continue as $title',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: accent,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: .13),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.arrow_forward_rounded, color: accent, size: 19),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
