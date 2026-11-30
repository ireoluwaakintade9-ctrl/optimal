import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class LiveClassSessionScreen extends StatefulWidget {
  final String title, teacher, subject, topic, level, language, students;
  final String classId, sessionId;
  const LiveClassSessionScreen({super.key, this.classId = '', this.sessionId = '', required this.title, required this.teacher, required this.subject, required this.topic, required this.level, required this.language, required this.students});
  @override State<LiveClassSessionScreen> createState() => _LiveClassSessionScreenState();
}

class _LiveClassSessionScreenState extends State<LiveClassSessionScreen> {
  bool handRaised = false;
  bool questionsOpen = false;
  final List<String> questions = [];

  DocumentReference<Map<String, dynamic>> get _session => FirebaseFirestore.instance.collection('classes').doc(widget.classId).collection('live_sessions').doc(widget.sessionId);

  Future<void> _toggleHand() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final hand = _session.collection('raised_hands').doc(user.uid);
    try {
      if (handRaised) {
        await hand.delete();
      } else {
        final profile = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
        await hand.set({'studentId': user.uid, 'studentName': profile.data()?['name'] ?? user.displayName ?? 'Student', 'raisedAt': FieldValue.serverTimestamp()});
      }
      if (mounted) setState(() => handRaised = !handRaised);
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not update your hand: $error')));
    }
  }

  void _askQuestion() {
    if (!questionsOpen) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('The teacher has not opened the Q&A session yet.')));
      return;
    }
    final controller = TextEditingController();
    showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('Ask a question'),
      content: TextField(controller: controller, autofocus: true, maxLines: 4, decoration: const InputDecoration(hintText: 'Write your question clearly…')),
      actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')), FilledButton(onPressed: () async { final value = controller.text.trim(); if (value.isEmpty) return; await _sendQuestion(value); if (dialogContext.mounted) Navigator.pop(dialogContext); }, child: const Text('Send question'))],
    )).whenComplete(controller.dispose);
  }

  Future<void> _sendQuestion(String value) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final profile = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      await _session.collection('questions').add({'studentId': user.uid, 'studentName': profile.data()?['name'] ?? user.displayName ?? 'Student', 'question': value, 'status': 'Awaiting response', 'createdAt': FieldValue.serverTimestamp()});
      if (mounted) setState(() => questions.add(value));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not send your question: $error')));
    }
  }

  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Live class'), actions: [IconButton(tooltip: 'Leave class', icon: const Icon(Icons.call_end_rounded), onPressed: () => Navigator.pop(context))]),
    body: Stack(children: [
      const Positioned(right: -110, top: -70, child: _Glow(size: 260, color: Color(0xFF634BFF))),
      const Positioned(left: -110, top: 420, child: _Glow(size: 220, color: Color(0xFF00C8FF))),
      ListView(padding: const EdgeInsets.fromLTRB(16, 6, 16, 30), children: [
        _StudioFrame(title: widget.title, teacher: widget.teacher), const SizedBox(height: 16),
        _LessonCard(widget: widget), const SizedBox(height: 16),
        _ParticipantsCard(count: widget.students), const SizedBox(height: 16),
        StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(stream: _session.snapshots(), builder: (context, snapshot) => _ParticipationCard(handRaised: handRaised, questionsOpen: snapshot.data?.data()?['questionsOpen'] == true, onHand: _toggleHand, onQuestion: _askQuestion)), const SizedBox(height: 16),
        _MyQuestions(questions: questions),
      ]),
    ]),
  );
}

class _StudioFrame extends StatelessWidget {
  const _StudioFrame({required this.title, required this.teacher});
  final String title;
  final String teacher;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 266,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          colors: [Color(0xFF171241), Color(0xFF071D30), Color(0xFF1D1453)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: const Color(0xFF79E9FA).withValues(alpha: .35)),
      ),
      child: Stack(
        children: [
          Positioned(right: -40, top: -55, child: _Glow(size: 180, color: const Color(0xFF00C8FF))),
          Positioned(
            left: 18,
            top: 17,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFFF4166).withValues(alpha: .16),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.sensors_rounded, size: 14, color: Color(0xFFFF6B86)),
                  SizedBox(width: 5),
                  Text('LIVE', style: TextStyle(color: Color(0xFFFFA1B0), fontSize: 10, fontWeight: FontWeight.w900)),
                ],
              ),
            ),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 76,
                  height: 76,
                  decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [Color(0xFF7354FF), Color(0xFF00C8FF)])),
                  child: const Icon(Icons.videocam_rounded, color: Colors.white, size: 36),
                ),
                const SizedBox(height: 15),
                const Text('Live learning studio', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 19)),
                const SizedBox(height: 5),
                Text('Waiting for ${teacher.isEmpty ? 'your teacher' : teacher}', style: const TextStyle(color: Color(0xFFCAC6E4), fontSize: 13)),
              ],
            ),
          ),
          Positioned(left: 18, bottom: 16, right: 18, child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w700))),
        ],
      ),
    );
  }
}

class _LessonCard extends StatelessWidget { const _LessonCard({required this.widget}); final LiveClassSessionScreen widget; @override Widget build(BuildContext context) => _GlassPanel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('NOW LEARNING', style: TextStyle(color: Color(0xFF67E6F3), fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: .8)), const SizedBox(height: 7), Text(widget.title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -.5)), const SizedBox(height: 5), Text('${widget.subject}  •  ${widget.topic}', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)), const SizedBox(height: 15), Wrap(spacing: 14, runSpacing: 8, children: [_Meta(icon: Icons.person_outline_rounded, text: widget.teacher), _Meta(icon: Icons.school_outlined, text: widget.level), _Meta(icon: Icons.language_rounded, text: widget.language)])])); }
class _Meta extends StatelessWidget { const _Meta({required this.icon, required this.text}); final IconData icon; final String text; @override Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 15, color: const Color(0xFF67E6F3)), const SizedBox(width: 4), Text(text, style: Theme.of(context).textTheme.labelSmall)]); }
class _ParticipantsCard extends StatelessWidget { const _ParticipantsCard({required this.count}); final String count; @override Widget build(BuildContext context) => _GlassPanel(child: Row(children: [Container(width: 44, height: 44, decoration: BoxDecoration(color: const Color(0xFF6C4EFF).withValues(alpha: .17), borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.groups_2_outlined, color: Color(0xFF9A86FF))), const SizedBox(width: 13), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Classroom community', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)), Text(count, style: Theme.of(context).textTheme.bodySmall)])), const Icon(Icons.chevron_right_rounded, color: Color(0xFF67E6F3))])); }
class _ParticipationCard extends StatelessWidget { const _ParticipationCard({required this.handRaised, required this.questionsOpen, required this.onHand, required this.onQuestion}); final bool handRaised, questionsOpen; final VoidCallback onHand, onQuestion; @override Widget build(BuildContext context) => _GlassPanel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [Container(width: 38, height: 38, decoration: BoxDecoration(color: const Color(0xFF00C8FF).withValues(alpha: .13), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.forum_outlined, color: Color(0xFF67E6F3))), const SizedBox(width: 10), Text('Join the discussion', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900))]), const SizedBox(height: 8), Text('Raise a hand or ask when your teacher opens Q&A.', style: Theme.of(context).textTheme.bodySmall), const SizedBox(height: 15), SizedBox(width: double.infinity, child: OutlinedButton.icon(onPressed: onHand, icon: Icon(handRaised ? Icons.pan_tool_rounded : Icons.pan_tool_outlined), label: Text(handRaised ? 'Lower my hand' : 'Raise my hand'))), const SizedBox(height: 9), SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: onQuestion, icon: const Icon(Icons.question_answer_outlined), label: const Text('Ask a question'))), const SizedBox(height: 11), Row(children: [Icon(questionsOpen ? Icons.check_circle_rounded : Icons.lock_outline_rounded, size: 15, color: questionsOpen ? const Color(0xFF41D99A) : const Color(0xFFFF8EA1)), const SizedBox(width: 6), Text(questionsOpen ? 'Q&A is open' : 'Q&A is currently closed', style: TextStyle(fontSize: 12, color: questionsOpen ? const Color(0xFF41D99A) : const Color(0xFFFF8EA1), fontWeight: FontWeight.w700))]) ])); }
class _MyQuestions extends StatelessWidget { const _MyQuestions({required this.questions}); final List<String> questions; @override Widget build(BuildContext context) => _GlassPanel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('My questions', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)), const SizedBox(height: 10), if (questions.isEmpty) Text('Questions you send during this class will stay here.', style: Theme.of(context).textTheme.bodySmall) else ...questions.map((question) => Padding(padding: const EdgeInsets.only(bottom: 9), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [const Icon(Icons.help_outline_rounded, color: Color(0xFF67E6F3), size: 18), const SizedBox(width: 8), Expanded(child: Text(question)), const Text('Sent', style: TextStyle(color: Color(0xFF67E6F3), fontSize: 10, fontWeight: FontWeight.w800))])))])); }
class _GlassPanel extends StatelessWidget { const _GlassPanel({required this.child}); final Widget child; @override Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: .53), borderRadius: BorderRadius.circular(21), border: Border.all(color: const Color(0xFF8B74FF).withValues(alpha: .27))), child: child); }
class _Glow extends StatelessWidget { const _Glow({required this.size, required this.color}); final double size; final Color color; @override Widget build(BuildContext context) => IgnorePointer(child: Container(width: size, height: size, decoration: BoxDecoration(shape: BoxShape.circle, color: color.withValues(alpha: .08), boxShadow: [BoxShadow(color: color.withValues(alpha: .18), blurRadius: 60, spreadRadius: 18)]))); }
