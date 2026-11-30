import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../services/class_service.dart';

class TeacherStudentsScreen extends StatelessWidget {
  const TeacherStudentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final service = ClassService();
    return Scaffold(
      appBar: AppBar(title: const Text('My Students')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: service.watchTeacherClasses(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Could not load your classes.'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final classes = snapshot.data!.docs
              .where((doc) => doc.data()['published'] == true)
              .toList();
          if (classes.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(28),
                child: Text(
                  'Publish a class to see the students who enroll in it.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: classes.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final classDoc = classes[index];
              final data = classDoc.data();
              return Card(
                clipBehavior: Clip.antiAlias,
                child: ExpansionTile(
                  leading: const Icon(Icons.school_outlined),
                  title: Text(data['title'] as String? ?? 'Class'),
                  subtitle: Text(
                    '${data['subject'] ?? 'Subject'} • '
                    '${data['educationLevel'] ?? 'Level'}',
                  ),
                  children: [
                    StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: service.watchClassStudents(classDoc.id),
                      builder: (context, rosterSnapshot) {
                        if (rosterSnapshot.hasError) {
                          return ListTile(
                            leading: const Icon(Icons.sync_problem_outlined),
                            title: const Text(
                              'Could not load this class roster.',
                            ),
                            subtitle: Text(rosterSnapshot.error.toString()),
                          );
                        }
                        if (!rosterSnapshot.hasData) {
                          return const Padding(
                            padding: EdgeInsets.all(16),
                            child: LinearProgressIndicator(),
                          );
                        }
                        final students = rosterSnapshot.data!.docs;
                        if (students.isEmpty) {
                          return const ListTile(
                            leading: Icon(Icons.people_outline),
                            title: Text('No students have enrolled yet.'),
                          );
                        }
                        return Column(
                          children: students.map((student) {
                            final name =
                                student.data()['studentName'] as String? ??
                                'Student';
                            return ListTile(
                              leading: CircleAvatar(
                                child: Text(
                                  name.trim().isEmpty
                                      ? '?'
                                      : name.trim()[0].toUpperCase(),
                                ),
                              ),
                              title: Text(name),
                            );
                          }).toList(),
                        );
                      },
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
