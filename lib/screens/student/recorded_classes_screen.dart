import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../services/class_service.dart';
import 'class_details_screen.dart';

class RecordedClassesScreen extends StatefulWidget {
  const RecordedClassesScreen({super.key});

  @override
  State<RecordedClassesScreen> createState() => _RecordedClassesScreenState();
}

class _RecordedClassesScreenState extends State<RecordedClassesScreen> {
  final _searchController = TextEditingController();
  final _classService = ClassService();
  String _selectedFilter = 'All';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Recorded Classes')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search classes, teachers, or subjects',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                          icon: const Icon(Icons.clear),
                        ),
                ),
              ),
            ),
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children:
                    [
                      'All',
                      'Primary',
                      'Secondary',
                      'College',
                      'University',
                      'Postgraduate',
                      'PhD',
                    ].map((level) {
                      final selected = _selectedFilter == level;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(level),
                          selected: selected,
                          onSelected: (_) =>
                              setState(() => _selectedFilter = level),
                        ),
                      );
                    }).toList(),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _classService.watchPublishedClasses(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const _RecordedClassesMessage(
                      icon: Icons.cloud_off_outlined,
                      title: 'Could not load recorded classes',
                      message: 'Check your connection and try again.',
                    );
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final query = _searchController.text.trim().toLowerCase();
                  final publishedClasses = snapshot.data!.docs;
                  final classes = publishedClasses.where((doc) {
                    final data = doc.data();
                    final recordingPath = data['recordingPath'];
                    if (recordingPath is! String || recordingPath.isEmpty) {
                      return false;
                    }
                    final level = data['educationLevel'] as String? ?? '';
                    if (_selectedFilter != 'All' && level != _selectedFilter) {
                      return false;
                    }
                    final searchable = [
                      data['title'],
                      data['subject'],
                      data['teacherName'],
                    ].whereType<String>().join(' ').toLowerCase();
                    return searchable.contains(query);
                  }).toList();

                  if (classes.isEmpty) {
                    final noFilters = query.isEmpty && _selectedFilter == 'All';
                    return _RecordedClassesMessage(
                      icon: Icons.video_library_outlined,
                      title: 'No recorded classes yet',
                      message: !noFilters
                          ? 'Try a different search or education level.'
                          : publishedClasses.isEmpty
                          ? 'No teacher has published a class with a recording yet. Ask your teacher to publish a class and add its lesson video.'
                          : 'There are published classes, but none has a video recording yet. A teacher needs to add a lesson video when publishing a class.',
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                    itemCount: classes.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final doc = classes[index];
                      final data = doc.data();
                      final title =
                          data['title'] as String? ?? 'Recorded class';
                      final subject = data['subject'] as String? ?? 'Subject';
                      final level =
                          data['educationLevel'] as String? ?? 'Level';
                      final teacher =
                          data['teacherName'] as String? ?? 'Teacher';
                      return Card(
                        clipBehavior: Clip.antiAlias,
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(16),
                          leading: Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.primary
                                  .withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: Icon(
                              Icons.play_circle_outline_rounded,
                              color: Theme.of(context).colorScheme.primary,
                              size: 32,
                            ),
                          ),
                          title: Text(
                            title,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 5),
                            child: Text('$subject • $level\nTeacher: $teacher'),
                          ),
                          isThreeLine: true,
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ClassDetailsScreen(
                                classId: doc.id,
                                classData: data,
                              ),
                            ),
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
    );
  }
}

class _RecordedClassesMessage extends StatelessWidget {
  const _RecordedClassesMessage({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 58, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 14),
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}
