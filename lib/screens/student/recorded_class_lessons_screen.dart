import 'package:flutter/material.dart';

import 'recorded_lesson_screen.dart';

class RecordedClassLessonsScreen extends StatelessWidget {
  final String classTitle;
  final String teacher;
  final String subject;
  final String level;

  const RecordedClassLessonsScreen({
    super.key,
    required this.classTitle,
    required this.teacher,
    required this.subject,
    required this.level,
  });

  static const List<Map<String, dynamic>> lessons = [
    {
      'title': 'Introduction to the Course',
      'duration': '12 min',
      'completed': true,
    },
    {
      'title': 'Understanding the Fundamentals',
      'duration': '18 min',
      'completed': true,
    },
    {'title': 'Core Concepts', 'duration': '24 min', 'completed': false},
    {'title': 'Practical Examples', 'duration': '21 min', 'completed': false},
    {'title': 'Final Review', 'duration': '15 min', 'completed': false},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Class Lessons')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // ==========================================================
            // CLASS HEADER
            // ==========================================================
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                color: Theme.of(context).colorScheme.primary
                    .withValues(alpha: 0.10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.video_library_outlined,
                    size: 42,
                    color: Theme.of(context).colorScheme.primary,
                  ),

                  const SizedBox(height: 16),

                  Text(
                    classTitle,
                    style: const TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    teacher,
                    style: const TextStyle(fontSize: 15, color: Colors.grey),
                  ),

                  const SizedBox(height: 14),

                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _InfoChip(icon: Icons.menu_book_outlined, text: subject),
                      _InfoChip(icon: Icons.school_outlined, text: level),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            // ==========================================================
            // LESSONS TITLE
            // ==========================================================
            const Text(
              'Lessons',
              style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 6),

            Text(
              '${lessons.length} lessons in this class',
              style: const TextStyle(color: Colors.grey),
            ),

            const SizedBox(height: 16),

            // ==========================================================
            // LESSON LIST
            // ==========================================================
            ...List.generate(lessons.length, (index) {
              final lesson = lessons[index];

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _LessonCard(
                  number: index + 1,
                  title: lesson['title'] as String,
                  duration: lesson['duration'] as String,
                  completed: lesson['completed'] as bool,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => RecordedLessonScreen(
                          classTitle: classTitle,
                          teacher: teacher,
                          subject: subject,
                          level: level,
                          lessonTitle: lesson['title'] as String,
                          duration: lesson['duration'] as String,
                          lessonNumber: index + 1,
                          totalLessons: lessons.length,
                        ),
                      ),
                    );
                  },
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

// ======================================================================
// LESSON CARD
// ======================================================================

class _LessonCard extends StatelessWidget {
  final int number;
  final String title;
  final String duration;
  final bool completed;
  final VoidCallback onTap;

  const _LessonCard({
    required this.number,
    required this.title,
    required this.duration,
    required this.completed,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // ========================================================
              // LESSON NUMBER / COMPLETION
              // ========================================================
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: completed
                      ? Colors.green.withValues(alpha: 0.12)
                      : primary.withValues(alpha: 0.10),
                ),
                child: Center(
                  child: completed
                      ? const Icon(Icons.check, color: Colors.green)
                      : Text(
                          '$number',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: primary,
                          ),
                        ),
                ),
              ),

              const SizedBox(width: 14),

              // ========================================================
              // LESSON INFORMATION
              // ========================================================
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Lesson $number',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    const SizedBox(height: 6),

                    Row(
                      children: [
                        const Icon(
                          Icons.access_time_outlined,
                          size: 15,
                          color: Colors.grey,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          duration,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // ========================================================
              // PLAY / REPLAY ICON
              // ========================================================
              Icon(
                completed ? Icons.replay : Icons.play_circle_outline,
                size: 30,
                color: primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ======================================================================
// INFORMATION CHIP
// ======================================================================

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoChip({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: primary),
          const SizedBox(width: 5),
          Text(text, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}
