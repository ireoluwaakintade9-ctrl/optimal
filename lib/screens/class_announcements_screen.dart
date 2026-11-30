import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ClassAnnouncementsScreen extends StatefulWidget {
  final String classId;
  final Map<String, dynamic> classData;
  final bool isTeacher;

  const ClassAnnouncementsScreen({
    super.key,
    required this.classId,
    required this.classData,
    required this.isTeacher,
  });

  @override
  State<ClassAnnouncementsScreen> createState() =>
      _ClassAnnouncementsScreenState();
}

class _ClassAnnouncementsScreenState extends State<ClassAnnouncementsScreen> {
  final _messageController = TextEditingController();
  bool _posting = false;

  CollectionReference<Map<String, dynamic>> get _announcements =>
      FirebaseFirestore.instance
          .collection('classes')
          .doc(widget.classId)
          .collection('announcements');

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _postAnnouncement() async {
    final message = _messageController.text.trim();
    final user = FirebaseAuth.instance.currentUser;
    if (message.isEmpty || user == null || _posting) return;

    setState(() => _posting = true);
    try {
      await _announcements.add({
        'message': message,
        'authorId': user.uid,
        'authorName': widget.classData['teacherName'] as String? ?? 'Teacher',
        'createdAt': FieldValue.serverTimestamp(),
      });
      _messageController.clear();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not post the announcement: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _posting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.classData['title'] as String? ?? 'Class';
    return Scaffold(
      appBar: AppBar(title: const Text('Class Announcements')),
      body: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.campaign_outlined),
            title: Text(title),
            subtitle: Text(
              widget.isTeacher
                  ? 'Updates shared with students enrolled in this class'
                  : 'Updates from your teacher',
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _announcements
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text('Could not load class announcements.'),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final posts = snapshot.data!.docs;
                if (posts.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Text(
                        widget.isTeacher
                            ? 'No announcements yet. Share an update with your class below.'
                            : 'Your teacher has not posted an announcement yet.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: posts.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final data = posts[index].data();
                    final timestamp = data['createdAt'];
                    final date = timestamp is Timestamp
                        ? timestamp.toDate().toLocal().toString().substring(
                            0,
                            16,
                          )
                        : 'Just now';
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.campaign_outlined, size: 19),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    data['authorName'] as String? ?? 'Teacher',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelLarge,
                                  ),
                                ),
                                Text(
                                  date,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(data['message'] as String? ?? ''),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          if (widget.isTeacher)
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        minLines: 1,
                        maxLines: 4,
                        maxLength: 1500,
                        decoration: const InputDecoration(
                          hintText: 'Write an announcement for your class',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: _posting ? null : _postAnnouncement,
                      icon: _posting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.send),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
