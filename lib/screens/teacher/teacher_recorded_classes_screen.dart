import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'create_class_screen.dart';
import '../../services/class_service.dart';
import '../class_questions_screen.dart';
import '../class_announcements_screen.dart';
import '../class_assignments_screen.dart';

class TeacherRecordedClassesScreen extends StatelessWidget {
  const TeacherRecordedClassesScreen({super.key});

  static final _classService = ClassService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Recorded Classes')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Manage your lessons',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Create recorded classes for students at different '
                'education levels.',
                style: TextStyle(fontSize: 15, color: Colors.grey),
              ),
              const SizedBox(height: 24),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.video_library_outlined, size: 42),
                      const SizedBox(height: 14),
                      const Text(
                        'Create a recorded class',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Add a class title, subject, education level, '
                        'description, and other lesson details.',
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const CreateClassScreen(),
                              ),
                            );
                          },
                          icon: const Icon(Icons.add),
                          label: const Text('Create Class'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Your published classes',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Classes you publish will appear here.',
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: _classService.watchTeacherClasses(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: Text(
                          'Could not load your classes: ${snapshot.error}',
                          textAlign: TextAlign.center,
                        ),
                      );
                    }
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final classes = snapshot.data!.docs
                        .where((doc) => doc.data()['published'] == true)
                        .toList();

                    if (classes.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.video_library_outlined,
                              size: 56,
                              color: Theme.of(context).colorScheme.primary
                                  .withValues(alpha: 0.5),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'No published classes yet',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    return ListView.separated(
                      itemCount: classes.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final data = classes[index].data();
                        return Card(
                          child: ListTile(
                            leading: const CircleAvatar(
                              child: Icon(Icons.menu_book_outlined),
                            ),
                            title: Text(
                              data['title'] as String? ?? 'Class',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            subtitle: Text(
                              '${data['subject'] ?? 'Subject'} • '
                              '${data['educationLevel'] ?? 'Level'}\n'
                              '${data['topic'] ?? ''}',
                            ),
                            isThreeLine: true,
                            trailing: Wrap(
                              children: [
                                IconButton(
                                  tooltip: 'Class announcements',
                                  icon: const Icon(Icons.campaign_outlined),
                                  onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ClassAnnouncementsScreen(
                                        classId: classes[index].id,
                                        classData: data,
                                        isTeacher: true,
                                      ),
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Class assignments',
                                  icon: const Icon(Icons.assignment_outlined),
                                  onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ClassAssignmentsScreen(
                                        classId: classes[index].id,
                                        classData: data,
                                        isTeacher: true,
                                      ),
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'View class questions',
                                  icon: const Icon(Icons.forum_outlined),
                                  onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ClassQuestionsScreen(
                                        classId: classes[index].id,
                                        classData: data,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
