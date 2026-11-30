import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/class_service.dart';
import '../widgets/profile_photo_avatar.dart';

class NotificationsScreen extends StatelessWidget {
  final String role;

  const NotificationsScreen({super.key, required this.role});

  bool get _isTeacher => role == 'Teacher';

  @override
  Widget build(BuildContext context) {
    final service = ClassService();
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _isTeacher ? service.watchTeacherClasses() : service.watchMyClasses(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return _MessageState(
            icon: Icons.notifications_off_outlined,
            title: 'Notifications are unavailable',
            detail: 'Please check your connection and try again.',
          );
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final classes = snapshot.data!.docs;
          if (classes.isEmpty) return _MessageState(
            icon: Icons.notifications_none_rounded,
            title: 'Nothing new yet',
            detail: _isTeacher
                ? 'Publish a class to receive enrollment updates here.'
                : 'Enroll in a class to receive learning updates here.',
          );
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(19, 18, 19, 17),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF251A53), Color(0xFF113A58)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .10),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: const Icon(
                        Icons.notifications_active_outlined,
                        color: Color(0xFF77E9F4),
                      ),
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isTeacher ? 'Class activity' : 'Learning updates',
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -.5,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _isTeacher
                                ? 'Student activity from your classes'
                                : 'Updates from your learning spaces',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 21),
              Text(
                _isTeacher
                    ? 'Recent student enrollments in your classes.'
                    : 'Announcements from classes you have joined.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 13),
              for (final classDoc in classes)
                _isTeacher
                    ? _EnrollmentNotification(
                        classId: classDoc.id,
                        classData: classDoc.data(),
                      )
                    : _AnnouncementNotification(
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

class _AnnouncementNotification extends StatelessWidget {
  final String classId;
  final Map<String, dynamic> classData;

  const _AnnouncementNotification({required this.classId, required this.classData});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: ClassService().watchClassAnnouncements(classId),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _NotificationCard(
            icon: Icons.school_outlined,
            title: classData['title']?.toString() ?? 'Your class',
            message: 'You are enrolled. Your teacher has not posted an update yet.',
            muted: true,
          );
        }
        final announcement = snapshot.data!.docs.first.data();
        return _NotificationCard(
          icon: Icons.campaign_outlined,
          title: classData['title']?.toString() ?? 'Class announcement',
          message: announcement['message']?.toString() ?? 'New class update',
          timestamp: _timestampText(announcement['createdAt']),
        );
      },
    );
  }
}

class _EnrollmentNotification extends StatelessWidget {
  final String classId;
  final Map<String, dynamic> classData;

  const _EnrollmentNotification({
    required this.classId,
    required this.classData,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('classes')
          .doc(classId)
          .collection('enrollments')
          .orderBy('enrolledAt', descending: true)
          .limit(1)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _NotificationCard(
            icon: Icons.groups_outlined,
            title: classData['title']?.toString() ?? 'Your class',
            message: 'No students have enrolled yet.',
            muted: true,
          );
        }
        final enrollment = snapshot.data!.docs.first.data();
        final name = enrollment['studentName']?.toString() ?? 'A student';
        return _NotificationCard(
          personName: name,
          photoBase64: enrollment['profilePhotoBase64'] as String?,
          title: classData['title']?.toString() ?? 'Your class',
          message: '$name enrolled in your class.',
          timestamp: _timestampText(enrollment['enrolledAt']),
        );
      },
    );
  }
}

class _NotificationCard extends StatelessWidget {
  final IconData? icon;
  final String? personName;
  final String? photoBase64;
  final String title;
  final String message;
  final String? timestamp;
  final bool muted;

  const _NotificationCard({
    this.icon,
    this.personName,
    this.photoBase64,
    required this.title,
    required this.message,
    this.timestamp,
    this.muted = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        gradient: muted
            ? null
            : LinearGradient(
                colors: [
                  scheme.surfaceContainerHighest,
                  scheme.surfaceContainerHighest.withValues(alpha: .70),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
        color: muted ? scheme.surfaceContainerHighest.withValues(alpha: .45) : null,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: muted
              ? scheme.outlineVariant.withValues(alpha: .30)
              : scheme.primary.withValues(alpha: .16),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (personName != null)
            _PersonAvatar(name: personName!, photoBase64: photoBase64)
          else
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: .13),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon ?? Icons.notifications_none_outlined, color: scheme.primary),
            ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    letterSpacing: -.25,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.32),
                ),
                if (timestamp != null) ...[
                  const SizedBox(height: 7),
                  Text(timestamp!, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PersonAvatar extends StatelessWidget {
  final String name;
  final String? photoBase64;

  const _PersonAvatar({required this.name, this.photoBase64});

  @override
  Widget build(BuildContext context) {
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();
    if (photoBase64?.isNotEmpty == true) {
      return ProfilePhotoAvatar(
        radius: 22,
        photoBase64: photoBase64,
        backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: .14),
        iconColor: Theme.of(context).colorScheme.primary,
      );
    }
    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [Color(0xFF7A5CFF), Color(0xFF36CBE7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Text(
        initials.isEmpty ? 'S' : initials,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w900,
          letterSpacing: .4,
        ),
      ),
    );
  }
}

class _MessageState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String detail;

  const _MessageState({required this.icon, required this.title, required this.detail});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 46, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 14),
          Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 7),
          Text(detail, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
    ),
  );
}

String _timestampText(dynamic value) {
  if (value is! Timestamp) return 'Just now';
  final difference = DateTime.now().difference(value.toDate());
  if (difference.inMinutes < 1) return 'Just now';
  if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
  if (difference.inHours < 24) return '${difference.inHours}h ago';
  return '${difference.inDays}d ago';
}
