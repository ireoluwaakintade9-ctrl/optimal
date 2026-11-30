import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ClassQuestionsScreen extends StatefulWidget {
  final String classId;
  final Map<String, dynamic> classData;

  const ClassQuestionsScreen({
    super.key,
    required this.classId,
    required this.classData,
  });

  @override
  State<ClassQuestionsScreen> createState() => _ClassQuestionsScreenState();
}

class _ClassQuestionsScreenState extends State<ClassQuestionsScreen> {
  final _questionController = TextEditingController();
  bool _sending = false;

  CollectionReference<Map<String, dynamic>> get _questions =>
      FirebaseFirestore.instance
          .collection('classes')
          .doc(widget.classId)
          .collection('questions');

  bool get _isTeacher =>
      FirebaseAuth.instance.currentUser?.uid == widget.classData['teacherId'];

  @override
  void dispose() {
    _questionController.dispose();
    super.dispose();
  }

  Future<void> _askQuestion() async {
    final user = FirebaseAuth.instance.currentUser;
    final question = _questionController.text.trim();
    if (user == null || question.isEmpty || _sending) return;

    setState(() => _sending = true);
    try {
      final profile = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      await _questions.add({
        'question': question,
        'studentId': user.uid,
        'studentName': profile.data()?['name'] ?? user.displayName ?? 'Student',
        'answer': null,
        'createdAt': FieldValue.serverTimestamp(),
        'answeredAt': null,
      });
      _questionController.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Your question was sent to the teacher.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not send your question: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _reply(String id, String currentAnswer) async {
    final controller = TextEditingController(text: currentAnswer);
    final answer = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reply to student'),
        content: TextField(
          controller: controller,
          autofocus: true,
          minLines: 2,
          maxLines: 6,
          decoration: const InputDecoration(hintText: 'Write your reply'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Send reply'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (answer == null || answer.isEmpty) return;

    try {
      await _questions.doc(id).update({
        'answer': answer,
        'answeredAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save the reply: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.classData['title'] as String? ?? 'Class';
    return Scaffold(
      appBar: AppBar(title: const Text('Class Q&A')),
      body: Column(
        children: [
          ListTile(
            title: Text(title, style: Theme.of(context).textTheme.titleMedium),
            subtitle: Text(_isTeacher ? 'Questions from your students' : 'Ask the teacher about this class'),
            leading: const Icon(Icons.forum_outlined),
          ),
          const Divider(height: 1),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _questions.orderBy('createdAt', descending: true).snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(child: Text('Could not load class questions.'));
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = snapshot.data!.docs;
                if (docs.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(28),
                      child: Text('No questions yet. Start the class discussion.', textAlign: TextAlign.center),
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data();
                    final answer = data['answer'] as String?;
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(data['studentName'] as String? ?? 'Student', style: Theme.of(context).textTheme.labelLarge),
                            const SizedBox(height: 8),
                            Text(data['question'] as String? ?? ''),
                            const Divider(height: 24),
                            if (answer == null || answer.isEmpty)
                              _isTeacher
                                  ? Align(
                                      alignment: Alignment.centerRight,
                                      child: TextButton.icon(
                                        onPressed: () => _reply(doc.id, ''),
                                        icon: const Icon(Icons.reply_outlined),
                                        label: const Text('Reply'),
                                      ),
                                    )
                                  : Text('Waiting for the teacher’s reply', style: Theme.of(context).textTheme.bodySmall)
                            else ...[
                              Text('Teacher reply', style: Theme.of(context).textTheme.labelLarge?.copyWith(color: Theme.of(context).colorScheme.primary)),
                              const SizedBox(height: 6),
                              Text(answer),
                              if (_isTeacher)
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    onPressed: () => _reply(doc.id, answer),
                                    child: const Text('Edit reply'),
                                  ),
                                ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          if (!_isTeacher)
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _questionController,
                        minLines: 1,
                        maxLines: 4,
                        decoration: const InputDecoration(hintText: 'Ask a question about this class'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: _sending ? null : _askQuestion,
                      icon: _sending
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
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
