import 'package:flutter/material.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/class_service.dart';
import '../../theme/optimal_theme.dart';
import '../class_questions_screen.dart';
import '../class_announcements_screen.dart';
import '../class_assignments_screen.dart';

class ClassDetailsScreen extends StatefulWidget {
  final String classId;
  final Map<String, dynamic> classData;

  const ClassDetailsScreen({
    super.key,
    required this.classId,
    required this.classData,
  });

  @override
  State<ClassDetailsScreen> createState() => _ClassDetailsScreenState();
}

class _ClassDetailsScreenState extends State<ClassDetailsScreen> {
  bool _enrolling = false;
  bool _checkingEnrollment = true;
  bool _isEnrolled = false;
  String? _openingMaterial;

  @override
  void initState() {
    super.initState();
    _checkEnrollment();
  }

  Future<void> _checkEnrollment() async {
    try {
      final service = ClassService();
      final enrolled = await service.isEnrolled(widget.classId);
      if (mounted) setState(() => _isEnrolled = enrolled);
      if (enrolled) {
        try {
          // Rewrites both sides of the enrollment atomically. This also
          // backfills the teacher roster for enrollments created before the
          // class-scoped roster was added.
          await service.enroll(widget.classId);
        } catch (error) {
          debugPrint('OPTIMAL roster sync failed: $error');
        }
      }
    } catch (_) {
      // The enrollment button remains available if the status check fails.
    } finally {
      if (mounted) setState(() => _checkingEnrollment = false);
    }
  }

  Future<void> _openMaterial(Map<String, dynamic> material) async {
    final name = material['name'] as String? ?? 'document';
    final path = material['path'] as String?;
    if (path == null || path.isEmpty) return;

    setState(() => _openingMaterial = path);
    try {
      final url = await FirebaseStorage.instance.ref(path).getDownloadURL();
      final opened = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
      if (!opened) {
        throw StateError('Your browser could not open the document.');
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not open $name: $error')));
    } finally {
      if (mounted) setState(() => _openingMaterial = null);
    }
  }

  Future<void> _watchRecording(String path) async {
    try {
      final videoUrl = path.startsWith('http')
          ? path
          : await FirebaseStorage.instance.ref(path).getDownloadURL();
      final opened = await launchUrl(
        Uri.parse(videoUrl),
        mode: LaunchMode.externalApplication,
      );
      if (!opened) throw StateError('Your browser could not open the video.');
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open the recorded class: $error')),
      );
    }
  }

  Future<void> _enroll() async {
    setState(() => _enrolling = true);
    try {
      await ClassService().enroll(widget.classId);
      if (!mounted) return;
      setState(() => _isEnrolled = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You are now enrolled in this class.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not enroll: $error')));
    } finally {
      if (mounted) setState(() => _enrolling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.classData;
    final title = data['title'] as String? ?? 'Class';
    final subject = data['subject'] as String? ?? 'Subject';
    final level = data['educationLevel'] as String? ?? 'Level';
    final teacher = data['teacherName'] as String? ?? 'Teacher';
    final materials = (data['materials'] as List<dynamic>? ?? [])
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();

    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final hasRecording = data['recordingPath'] is String &&
        (data['recordingPath'] as String).isNotEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text('Class details')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            SizedBox(
              height: 244,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const _ClassLearningBanner(),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      gradient: LinearGradient(
                        begin: Alignment.bottomLeft,
                        end: Alignment.topRight,
                        colors: [
                          const Color(0xFF100C28).withValues(alpha: .88),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF66DDE9).withValues(alpha: .18),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'CLASSROOM',
                            style: TextStyle(
                              color: Color(0xFF75E8F2),
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              letterSpacing: .65,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'with $teacher',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: Colors.white.withValues(alpha: .84),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _DetailPill(icon: Icons.menu_book_outlined, label: subject),
                _DetailPill(icon: Icons.school_outlined, label: level),
                _DetailPill(
                  icon: Icons.topic_outlined,
                  label: data['topic'] as String? ?? 'Topic',
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              'About this class',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest.withValues(alpha: .42),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text(
                data['description'] as String? ?? 'No class description yet.',
                style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
              ),
            ),
            if (_isEnrolled) ...[
              const SizedBox(height: 22),
              Text(
                'Your class space',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              if (hasRecording)
                _ClassActionTile(
                  icon: Icons.play_circle_fill_rounded,
                  title: 'Watch recorded class',
                  subtitle: 'Open the lesson video',
                  accent: const Color(0xFF75E8F2),
                  onTap: () => _watchRecording(data['recordingPath'] as String),
                ),
              if (hasRecording) const SizedBox(height: 10),
              _ClassActionTile(
                icon: Icons.campaign_outlined,
                title: 'Class announcements',
                subtitle: 'Read updates from your teacher',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ClassAnnouncementsScreen(
                      classId: widget.classId,
                      classData: data,
                      isTeacher: false,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              _ClassActionTile(
                icon: Icons.assignment_outlined,
                title: 'Assignments',
                subtitle: 'Complete class work and view feedback',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ClassAssignmentsScreen(
                      classId: widget.classId,
                      classData: data,
                      isTeacher: false,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              _ClassActionTile(
                icon: Icons.forum_outlined,
                title: 'Class questions',
                subtitle: 'Ask the teacher and view replies',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ClassQuestionsScreen(
                      classId: widget.classId,
                      classData: data,
                    ),
                  ),
                ),
              ),
            ],
            if (materials.isNotEmpty && _isEnrolled) ...[
              const SizedBox(height: 22),
              Text(
                'Study materials',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              ...materials.map((material) {
                final path = material['path'] as String? ?? '';
                final name = material['name'] as String? ?? 'Document';
                final opening = _openingMaterial == path;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _ClassActionTile(
                    icon: Icons.description_outlined,
                    title: name,
                    subtitle: 'Open lecture note or class document',
                    trailing: opening
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.open_in_new_rounded),
                    onTap: _openingMaterial == null
                        ? () => _openMaterial(material)
                        : null,
                  ),
                );
              }),
            ],
            const SizedBox(height: 24),
            SizedBox(
              height: 54,
              child: FilledButton.icon(
                onPressed: _enrolling || _checkingEnrollment || _isEnrolled
                    ? null
                    : _enroll,
                icon: Icon(
                  _isEnrolled
                      ? Icons.check_circle_outline
                      : Icons.bookmark_add_outlined,
                ),
                label: Text(
                  _checkingEnrollment
                      ? 'Checking enrollment…'
                      : _enrolling
                      ? 'Enrolling…'
                      : _isEnrolled
                      ? 'You are enrolled'
                      : 'Enroll in class',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

}

class _DetailPill extends StatelessWidget {
  const _DetailPill({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(maxWidth: 190),
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.primary.withValues(alpha: .10),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 6),
        Flexible(
          child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ],
    ),
  );
}

class _ClassActionTile extends StatelessWidget {
  const _ClassActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.accent,
    this.trailing,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final Color? accent;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final color = accent ?? Theme.of(context).colorScheme.primary;
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: .45),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .14),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 3),
                    Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              trailing ?? const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}

class _ClassLearningBanner extends StatelessWidget {
  const _ClassLearningBanner();

  @override
  Widget build(BuildContext context) => Container(
    height: 190,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(24),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          OptimalColors.accent,
          Color(0xFF625BEB),
          OptimalColors.accent2,
        ],
      ),
      boxShadow: [
        BoxShadow(
          color: OptimalColors.accent.withValues(alpha: 0.22),
          blurRadius: 24,
          offset: const Offset(0, 10),
        ),
      ],
    ),
    child: const CustomPaint(painter: _LearningBannerPainter()),
  );
}

class _LearningBannerPainter extends CustomPainter {
  const _LearningBannerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final white = Paint()..color = Colors.white.withValues(alpha: 0.13);
    canvas.drawCircle(Offset(w * 0.12, h * 0.12), h * 0.52, white);
    canvas.drawCircle(Offset(w * 0.91, h * 0.93), h * 0.66, white);
    canvas.drawCircle(
      Offset(w * 0.77, h * 0.18),
      h * 0.17,
      Paint()..color = Colors.white.withValues(alpha: 0.10),
    );

    final bookWidth = (w * 0.40).clamp(180.0, 320.0);
    final center = Offset(w * 0.5, h * 0.60);
    final left = center.dx - bookWidth / 2;
    final baseY = h * 0.84;
    final backBookPaint = Paint()..color = const Color(0xFFFFD166);
    final middleBookPaint = Paint()..color = const Color(0xFF00D4E8);
    final bookRadius = Radius.circular(h * 0.045);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left + 12, baseY - 2, bookWidth - 24, h * 0.09),
        bookRadius,
      ),
      backBookPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left + 3, baseY - h * 0.08, bookWidth - 6, h * 0.085),
        bookRadius,
      ),
      middleBookPaint,
    );

    final spine = Offset(center.dx, h * 0.39);
    final pageBottom = Offset(center.dx, baseY - h * 0.08);
    final pagePaint = Paint()..color = const Color(0xFFF9F7FF);
    final pageEdge = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;

    final leftPage = Path()
      ..moveTo(spine.dx, spine.dy)
      ..quadraticBezierTo(left + bookWidth * 0.22, h * 0.34, left, h * 0.40)
      ..lineTo(left + 5, pageBottom.dy - 8)
      ..quadraticBezierTo(
        left + bookWidth * 0.25,
        pageBottom.dy - 12,
        pageBottom.dx,
        pageBottom.dy,
      );
    leftPage.close();
    final rightPage = Path()
      ..moveTo(spine.dx, spine.dy)
      ..quadraticBezierTo(
        left + bookWidth * 0.78,
        h * 0.34,
        left + bookWidth,
        h * 0.40,
      )
      ..lineTo(left + bookWidth - 5, pageBottom.dy - 8)
      ..quadraticBezierTo(
        left + bookWidth * 0.75,
        pageBottom.dy - 12,
        pageBottom.dx,
        pageBottom.dy,
      );
    rightPage.close();
    canvas.drawPath(leftPage, pagePaint);
    canvas.drawPath(rightPage, pagePaint);
    canvas.drawPath(leftPage, pageEdge);
    canvas.drawPath(rightPage, pageEdge);

    final pageLine = Paint()
      ..color = OptimalColors.accent.withValues(alpha: 0.35)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    for (var row = 0; row < 3; row++) {
      final y = h * (0.51 + row * 0.075);
      canvas.drawLine(
        Offset(left + bookWidth * 0.10, y),
        Offset(center.dx - bookWidth * 0.06, y + 2),
        pageLine,
      );
      canvas.drawLine(
        Offset(center.dx + bookWidth * 0.06, y + 2),
        Offset(left + bookWidth * 0.90, y),
        pageLine,
      );
    }
    canvas.drawLine(
      spine,
      pageBottom,
      Paint()
        ..color = OptimalColors.accent.withValues(alpha: 0.30)
        ..strokeWidth = 2,
    );

    _drawSparkle(canvas, Offset(w * 0.25, h * 0.35), h * 0.10, Colors.white);
    _drawSparkle(
      canvas,
      Offset(w * 0.73, h * 0.32),
      h * 0.075,
      const Color(0xFFFFE082),
    );
    _drawSparkle(canvas, Offset(w * 0.78, h * 0.70), h * 0.055, Colors.white);
  }

  void _drawSparkle(Canvas canvas, Offset center, double radius, Color color) {
    final path = Path()
      ..moveTo(center.dx, center.dy - radius)
      ..quadraticBezierTo(
        center.dx + radius * 0.18,
        center.dy - radius * 0.18,
        center.dx + radius,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx + radius * 0.18,
        center.dy + radius * 0.18,
        center.dx,
        center.dy + radius,
      )
      ..quadraticBezierTo(
        center.dx - radius * 0.18,
        center.dy + radius * 0.18,
        center.dx - radius,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx - radius * 0.18,
        center.dy - radius * 0.18,
        center.dx,
        center.dy - radius,
      )
      ..close();
    canvas.drawPath(path, Paint()..color = color.withValues(alpha: 0.9));
  }

  @override
  bool shouldRepaint(covariant _LearningBannerPainter oldDelegate) => false;
}
