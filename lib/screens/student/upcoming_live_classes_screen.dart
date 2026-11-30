import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../services/class_service.dart';
import 'live_class_session_screen.dart';

class UpcomingLiveClassesScreen extends StatelessWidget {
  const UpcomingLiveClassesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Live classes')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: ClassService().watchMyClasses(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return const _LiveMessage(
            icon: Icons.wifi_off_outlined,
            title: 'Could not load live classes',
            detail: 'Please check your connection and try again.',
          );
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final classes = snapshot.data!.docs;
          if (classes.isEmpty) return const _LiveMessage(
            icon: Icons.school_outlined,
            title: 'Join a class first',
            detail: 'Once you enroll in a class, its live sessions will appear here.',
          );
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 30),
            children: [
              Container(
                padding: const EdgeInsets.all(19),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF2A1C5A), Color(0xFF0B4563)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(23),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('YOUR LIVE SESSIONS', style: TextStyle(color: Color(0xFF75EAF4), fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: .7)),
                  const SizedBox(height: 8),
                  Text('Learn together, live.', style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 5),
                  Text('Sessions scheduled by teachers in your enrolled classes.', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.white70)),
                ]),
              ),
              const SizedBox(height: 21),
              for (final classDoc in classes) _ClassLiveSessions(
                classId: classDoc.id,
                classData: classDoc.data(),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ClassLiveSessions extends StatelessWidget {
  const _ClassLiveSessions({required this.classId, required this.classData});
  final String classId;
  final Map<String, dynamic> classData;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('classes').doc(classId).collection('live_sessions').orderBy('createdAt', descending: true).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError || !snapshot.hasData || snapshot.data!.docs.isEmpty) return const SizedBox.shrink();
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(classData['title']?.toString() ?? 'Class', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          for (final document in snapshot.data!.docs) ...[
            _LiveSessionCard(
              classId: classId,
              sessionId: document.id,
              data: document.data(),
            ),
            const SizedBox(height: 13),
          ],
        ]);
      },
    );
  }
}

class _LiveSessionCard extends StatelessWidget {
  const _LiveSessionCard({
    required this.classId,
    required this.sessionId,
    required this.data,
  });
  final String classId;
  final String sessionId;
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final status = data['status']?.toString() ?? 'Scheduled';
    final isLive = status == 'Live';
    final accent = isLive ? const Color(0xFFFF5E74) : const Color(0xFF66DDE9);
    final savedTeacherName = data['teacherName']?.toString().trim();
    final teacherName = savedTeacherName?.isNotEmpty == true
        ? savedTeacherName!
        : 'Your teacher';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: .55),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withValues(alpha: .35)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 46, height: 46,
            decoration: BoxDecoration(color: accent.withValues(alpha: .14), borderRadius: BorderRadius.circular(14)),
            child: Icon(isLive ? Icons.sensors : Icons.calendar_month_outlined, color: accent),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(data['title']?.toString() ?? 'Live session', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
            const SizedBox(height: 3),
            Text('${data['subject'] ?? 'Subject'} • ${data['topic'] ?? 'Topic'}', style: Theme.of(context).textTheme.bodySmall),
          ])),
          Text(status.toUpperCase(), style: TextStyle(color: accent, fontSize: 10, fontWeight: FontWeight.w900)),
        ]),
        const SizedBox(height: 13),
        Text('${data['date'] ?? ''} • ${data['time'] ?? ''}', style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 5),
        Text('Teacher: $teacherName', style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 14),
        SizedBox(width: double.infinity, child: FilledButton.icon(
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => LiveClassSessionScreen(
            classId: classId,
            sessionId: sessionId,
            title: data['title']?.toString() ?? 'Live session',
            teacher: teacherName,
            subject: data['subject']?.toString() ?? 'Subject',
            topic: data['topic']?.toString() ?? 'Topic',
            level: data['level']?.toString() ?? 'Level',
            language: data['language']?.toString() ?? 'English',
            students: 'Your class',
          ))),
          icon: Icon(isLive ? Icons.play_circle_outline : Icons.visibility_outlined),
          label: Text(isLive ? 'Join live class' : 'View session'),
        )),
      ]),
    );
  }
}

class _LiveMessage extends StatelessWidget {
  const _LiveMessage({required this.icon, required this.title, required this.detail});
  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) => Center(child: Padding(
    padding: const EdgeInsets.all(32),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 52, color: Theme.of(context).colorScheme.primary),
      const SizedBox(height: 14),
      Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
      const SizedBox(height: 7),
      Text(detail, textAlign: TextAlign.center),
    ]),
  ));
}
