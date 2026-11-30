import 'package:flutter/material.dart';

import '../../services/class_service.dart';
import '../notifications_screen.dart';
import 'teacher_profile_screen.dart';
import 'teacher_recorded_classes_screen.dart';
import 'teacher_live_classes_screen.dart';

class TeacherDashboardScreen extends StatelessWidget {
  final String teacherName;

  const TeacherDashboardScreen({super.key, required this.teacherName});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Teacher Dashboard'),
        actions: [
          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const NotificationsScreen(role: 'Teacher'),
                ),
              );
            },
            icon: const Icon(Icons.notifications_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Welcome, $teacherName 👋',
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Teach, create, and connect with your students.',
                style: TextStyle(fontSize: 15, color: Colors.grey),
              ),
              const SizedBox(height: 28),
              const Text(
                'Teaching tools',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),

              _DashboardCard(
                icon: Icons.video_library_outlined,
                title: 'Recorded Classes',
                description: 'Create and manage your recorded lessons.',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          const TeacherRecordedClassesScreen(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 14),

              _DashboardCard(
                icon: Icons.video_call_outlined,
                title: 'Live Classes',
                description: 'Schedule and host live teaching sessions.',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const TeacherLiveClassesScreen(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 14),

              _DashboardCard(
                icon: Icons.short_text,
                title: 'Short Educational Videos',
                description: 'Share short lessons and educational content.',
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Short video tools will be connected later.',
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 28),

              const Text(
                'Your teaching',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),

              const _LiveTeacherStats(),
              const SizedBox(height: 28),

              _DashboardCard(
                icon: Icons.person_outline,
                title: 'Teacher Profile',
                description: 'View and manage your teaching information.',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const TeacherProfileScreen(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class _LiveTeacherStats extends StatelessWidget {
  const _LiveTeacherStats();

  @override
  Widget build(BuildContext context) {
    final service = ClassService();
    return StreamBuilder(
      stream: service.watchTeacherClasses(),
      builder: (context, classSnapshot) {
        if (!classSnapshot.hasData) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final classes = classSnapshot.data!.docs;
        final videos = classes
            .where((document) {
              final path = document.data()['recordingPath'];
              return path is String && path.isNotEmpty;
            })
            .length;
        return StreamBuilder(
          stream: service.watchTeacherEnrollments(),
          builder: (context, studentSnapshot) {
            final students = studentSnapshot.hasData
                ? studentSnapshot.data!.docs.length
                : 0;
            return Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        icon: Icons.menu_book_outlined,
                        title: 'Classes',
                        value: '${classes.length}',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        icon: Icons.people_outline,
                        title: 'Students',
                        value: '$students',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Expanded(
                      child: _StatCard(
                        icon: Icons.live_tv_outlined,
                        title: 'Live Sessions',
                        value: '0',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        icon: Icons.play_circle_outline,
                        title: 'Videos',
                        value: '$videos',
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _DashboardCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;

  const _DashboardCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: Theme.of(context).colorScheme.primary
                      .withValues(alpha: 0.10),
                ),
                child: Icon(
                  icon,
                  size: 28,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      description,
                      style: const TextStyle(fontSize: 13, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios, size: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const _StatCard({
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, size: 28, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 10),
            Text(
              value,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}
