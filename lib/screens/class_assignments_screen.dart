import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ClassAssignmentsScreen extends StatelessWidget {
  const ClassAssignmentsScreen({
    super.key,
    required this.classId,
    required this.classData,
    required this.isTeacher,
  });

  final String classId;
  final Map<String, dynamic> classData;
  final bool isTeacher;

  CollectionReference<Map<String, dynamic>> get _assignments =>
      FirebaseFirestore.instance
          .collection('classes')
          .doc(classId)
          .collection('assignments');

  Future<void> _createAssignment(BuildContext context) async {
    final title = TextEditingController();
    final instructions = TextEditingController();
    DateTime dueDate = DateTime.now().add(const Duration(days: 7));
    final result = await showDialog<_AssignmentDraft>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Create assignment'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: title,
                  maxLength: 140,
                  decoration: const InputDecoration(labelText: 'Assignment title'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: instructions,
                  minLines: 3,
                  maxLines: 6,
                  maxLength: 3000,
                  decoration: const InputDecoration(
                    labelText: 'Instructions',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 8),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event_outlined),
                  title: const Text('Due date'),
                  subtitle: Text(_dateLabel(dueDate)),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 730)),
                      initialDate: dueDate,
                    );
                    if (picked != null) setDialogState(() => dueDate = picked);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
            FilledButton(
              onPressed: () {
                if (title.text.trim().isEmpty || instructions.text.trim().isEmpty) return;
                Navigator.pop(
                  dialogContext,
                  _AssignmentDraft(title.text.trim(), instructions.text.trim(), dueDate),
                );
              },
              child: const Text('Publish'),
            ),
          ],
        ),
      ),
    );
    title.dispose();
    instructions.dispose();
    if (result == null) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      await _assignments.add({
        'title': result.title,
        'instructions': result.instructions,
        'dueAt': Timestamp.fromDate(result.dueDate),
        'teacherId': user.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      if (context.mounted) _message(context, 'Could not publish assignment: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = classData['title']?.toString() ?? 'Class';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Assignments'),
        actions: [
          if (isTeacher)
            IconButton(
              tooltip: 'Create assignment',
              icon: const Icon(Icons.add_task_outlined),
              onPressed: () => _createAssignment(context),
            ),
        ],
      ),
      floatingActionButton: isTeacher
          ? FloatingActionButton.extended(
              onPressed: () => _createAssignment(context),
              icon: const Icon(Icons.add),
              label: const Text('New assignment'),
            )
          : null,
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _assignments.orderBy('dueAt').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return _ErrorState(error: snapshot.error.toString());
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final assignments = snapshot.data!.docs;
          if (assignments.isEmpty) {
            return _EmptyState(isTeacher: isTeacher, classTitle: title);
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF281C59), Color(0xFF0F3A59)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('CLASS WORK', style: TextStyle(color: Color(0xFF76E8F5), fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: .7)),
                    const SizedBox(height: 7),
                    Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 4),
                    Text(
                      isTeacher ? 'Create tasks and guide your students.' : 'Complete your tasks and submit your work.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.white70),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              for (final assignment in assignments) ...[
                _AssignmentCard(
                  assignmentId: assignment.id,
                  classId: classId,
                  data: assignment.data(),
                  isTeacher: isTeacher,
                ),
                const SizedBox(height: 11),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _AssignmentCard extends StatelessWidget {
  const _AssignmentCard({required this.assignmentId, required this.classId, required this.data, required this.isTeacher});
  final String assignmentId;
  final String classId;
  final Map<String, dynamic> data;
  final bool isTeacher;

  @override
  Widget build(BuildContext context) {
    final due = data['dueAt'] is Timestamp ? (data['dueAt'] as Timestamp).toDate() : null;
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: .52),
      borderRadius: BorderRadius.circular(19),
      child: InkWell(
        borderRadius: BorderRadius.circular(19),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AssignmentDetailScreen(
              classId: classId,
              assignmentId: assignmentId,
              assignment: data,
              isTeacher: isTeacher,
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Row(
            children: [
              Container(
                width: 46, height: 46,
                decoration: BoxDecoration(color: const Color(0xFF765AFF).withValues(alpha: .17), borderRadius: BorderRadius.circular(14)),
                child: const Icon(Icons.assignment_rounded, color: Color(0xFF9E8CFF)),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(data['title']?.toString() ?? 'Assignment', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w900)),
                  const SizedBox(height: 4),
                  Text(due == null ? 'No due date' : 'Due ${_dateLabel(due)}', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                ]),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}

class AssignmentDetailScreen extends StatelessWidget {
  const AssignmentDetailScreen({super.key, required this.classId, required this.assignmentId, required this.assignment, required this.isTeacher});
  final String classId;
  final String assignmentId;
  final Map<String, dynamic> assignment;
  final bool isTeacher;

  CollectionReference<Map<String, dynamic>> get _submissions => FirebaseFirestore.instance
      .collection('classes').doc(classId).collection('assignments').doc(assignmentId).collection('submissions');

  Future<void> _submit(BuildContext context, Map<String, dynamic>? existing) async {
    final controller = TextEditingController(text: existing?['response'] as String? ?? '');
    final response = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Submit your work'),
        content: TextField(controller: controller, minLines: 5, maxLines: 9, maxLength: 5000, decoration: const InputDecoration(hintText: 'Write your answer or submission here', alignLabelWithHint: true)),
        actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text.trim()), child: const Text('Submit'))],
      ),
    );
    controller.dispose();
    if (response == null || response.isEmpty) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final profile = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
    try {
      await _submissions.doc(user.uid).set({
        'studentId': user.uid,
        'studentName': profile.data()?['name'] ?? user.displayName ?? 'Student',
        'response': response,
        'submittedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (error) { if (context.mounted) _message(context, 'Could not submit your work: $error'); }
  }

  Future<void> _feedback(BuildContext context, DocumentSnapshot<Map<String, dynamic>> submission) async {
    final controller = TextEditingController(text: submission.data()?['feedback'] as String? ?? '');
    final text = await showDialog<String>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('Give feedback'), content: TextField(controller: controller, minLines: 3, maxLines: 7, maxLength: 3000, decoration: const InputDecoration(hintText: 'Write helpful feedback', alignLabelWithHint: true)),
      actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text.trim()), child: const Text('Save feedback'))],
    ));
    controller.dispose();
    if (text == null || text.isEmpty) return;
    await submission.reference.update({'feedback': text, 'feedbackAt': FieldValue.serverTimestamp()});
  }

  @override
  Widget build(BuildContext context) {
    final due = assignment['dueAt'] is Timestamp ? (assignment['dueAt'] as Timestamp).toDate() : null;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return Scaffold(
      appBar: AppBar(title: const Text('Assignment details')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(assignment['title']?.toString() ?? 'Assignment', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        if (due != null) Chip(avatar: const Icon(Icons.event_outlined, size: 17), label: Text('Due ${_dateLabel(due)}')),
        const SizedBox(height: 13),
        Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: .5), borderRadius: BorderRadius.circular(18)), child: Text(assignment['instructions']?.toString() ?? '', style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.5))),
        const SizedBox(height: 23),
        if (isTeacher) _TeacherSubmissions(stream: _submissions.orderBy('submittedAt', descending: true).snapshots(), onFeedback: _feedback) else StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: uid == null ? null : _submissions.doc(uid).snapshots(),
          builder: (context, snapshot) {
            final submission = snapshot.data?.data();
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Your submission', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)), const SizedBox(height: 9),
              if (submission == null) Text('You have not submitted this assignment yet.', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)) else _StudentSubmission(data: submission),
              const SizedBox(height: 14), SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: () => _submit(context, submission), icon: const Icon(Icons.send_outlined), label: Text(submission == null ? 'Submit assignment' : 'Update submission'))),
            ]);
          },
        ),
      ]),
    );
  }
}

class _TeacherSubmissions extends StatelessWidget { const _TeacherSubmissions({required this.stream, required this.onFeedback}); final Stream<QuerySnapshot<Map<String, dynamic>>> stream; final Future<void> Function(BuildContext, DocumentSnapshot<Map<String, dynamic>>) onFeedback;
  @override Widget build(BuildContext context) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(stream: stream, builder: (context, snapshot) { if (!snapshot.hasData) return const Center(child: CircularProgressIndicator()); final docs = snapshot.data!.docs; if (docs.isEmpty) return const Text('No student submissions yet.'); return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Student submissions', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)), const SizedBox(height: 9), ...docs.map((doc) { final data = doc.data(); final feedback = data['feedback'] as String?; return Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(data['studentName']?.toString() ?? 'Student', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w900)), const SizedBox(height: 7), Text(data['response']?.toString() ?? ''), if (feedback?.isNotEmpty == true) ...[const Divider(height: 22), Text('Your feedback', style: Theme.of(context).textTheme.labelLarge?.copyWith(color: Theme.of(context).colorScheme.primary)), const SizedBox(height: 4), Text(feedback!)], Align(alignment: Alignment.centerRight, child: TextButton.icon(onPressed: () => onFeedback(context, doc), icon: const Icon(Icons.rate_review_outlined), label: Text(feedback?.isNotEmpty == true ? 'Edit feedback' : 'Give feedback')))]))); })]); }); }

class _StudentSubmission extends StatelessWidget { const _StudentSubmission({required this.data}); final Map<String, dynamic> data;
  @override Widget build(BuildContext context) { final feedback = data['feedback'] as String?; return Container(padding: const EdgeInsets.all(15), decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: .5), borderRadius: BorderRadius.circular(18)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(data['response']?.toString() ?? ''), if (feedback?.isNotEmpty == true) ...[const Divider(height: 24), Text('Teacher feedback', style: Theme.of(context).textTheme.labelLarge?.copyWith(color: Theme.of(context).colorScheme.primary)), const SizedBox(height: 5), Text(feedback!)] ])); }
}

class _EmptyState extends StatelessWidget { const _EmptyState({required this.isTeacher, required this.classTitle}); final bool isTeacher; final String classTitle;
  @override Widget build(BuildContext context) => Center(child: Padding(padding: const EdgeInsets.all(32), child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.assignment_outlined, size: 52, color: Theme.of(context).colorScheme.primary), const SizedBox(height: 14), Text(isTeacher ? 'No assignments yet' : 'No assignments yet', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)), const SizedBox(height: 7), Text(isTeacher ? 'Create the first task for $classTitle.' : 'Your teacher has not set a task for this class.', textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium)]))); }
class _ErrorState extends StatelessWidget { const _ErrorState({required this.error}); final String error; @override Widget build(BuildContext context) => Center(child: Padding(padding: const EdgeInsets.all(28), child: Text('Could not load assignments.\n$error', textAlign: TextAlign.center))); }
class _AssignmentDraft { const _AssignmentDraft(this.title, this.instructions, this.dueDate); final String title; final String instructions; final DateTime dueDate; }
String _dateLabel(DateTime date) => '${date.day}/${date.month}/${date.year}';
void _message(BuildContext context, String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
