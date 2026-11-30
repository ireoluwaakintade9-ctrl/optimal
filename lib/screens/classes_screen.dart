import 'package:flutter/material.dart';

import 'teacher/teacher_live_classes_screen.dart';
import 'student/upcoming_live_classes_screen.dart';
import 'student/discover_classes_screen.dart';
import 'student/my_classes_screen.dart';
import 'student/recorded_classes_screen.dart';
import 'teacher/create_class_screen.dart';
import 'teacher/teacher_recorded_classes_screen.dart';
import 'teacher/teacher_students_screen.dart';

class ClassesScreen extends StatelessWidget {
  final String role;
  const ClassesScreen({super.key, required this.role});

  bool get isTeacher => role.toLowerCase() == 'teacher';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme;
    final actions = isTeacher
        ? <_ClassAction>[
            _ClassAction(
              'Create a class',
              'Publish a lesson for your students',
              Icons.add_box_outlined,
              () => _open(context, const CreateClassScreen()),
              true,
            ),
            _ClassAction(
              'Live hub',
              'Schedule and host sessions',
              Icons.live_tv_outlined,
              () => _open(context, const TeacherLiveClassesScreen()),
            ),
            _ClassAction(
              'Recorded lessons',
              'Manage your published classes',
              Icons.video_library_outlined,
              () => _open(context, const TeacherRecordedClassesScreen()),
            ),
            _ClassAction(
              'My students',
              'View class enrollments',
              Icons.people_outline,
              () => _open(context, const TeacherStudentsScreen()),
            ),
          ]
        : <_ClassAction>[
            _ClassAction(
              'Discover classes',
              'Find a course to learn from',
              Icons.search_rounded,
              () => _open(context, const DiscoverClassesScreen()),
              true,
            ),
            _ClassAction(
              'My classes',
              'Continue your enrolled courses',
              Icons.school_outlined,
              () => _open(context, const MyClassesScreen()),
            ),
            _ClassAction(
              'Live now',
              'See sessions from your teachers',
              Icons.sensors_rounded,
              () => _open(context, const UpcomingLiveClassesScreen()),
            ),
            _ClassAction(
              'Recorded lessons',
              'Learn at your own pace',
              Icons.play_circle_outline,
              () => _open(context, const RecordedClassesScreen()),
            ),
          ];

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          sliver: SliverList.list(
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: color.primary.withValues(alpha: .13),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Text(
                      isTeacher ? 'TEACHER MODE' : 'STUDENT MODE',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: color.primary,
                        fontWeight: FontWeight.w800,
                        letterSpacing: .7,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Icon(Icons.circle, size: 8, color: const Color(0xFF38EF7D)),
                  const SizedBox(width: 6),
                  Text(
                    'Online',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: color.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                isTeacher ? 'Your classroom' : 'Your learning space',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.7,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                isTeacher
                    ? 'Create lessons, host sessions, and stay connected with students.'
                    : 'Find a class, meet your teachers, and keep learning.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: color.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 18),
              _FeaturedClassAction(action: actions.first),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Explore your classroom',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    '${actions.length - 1} more',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: color.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth >= 680 ? 4 : 2;
                  final ratio = columns == 4 ? 1.25 : 1.15;
                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: actions.length - 1,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: ratio,
                    ),
                    itemBuilder: (context, index) =>
                        _ClassActionCard(action: actions[index + 1]),
                  );
                },
              ),
              const SizedBox(height: 18),
              _ClassTip(isTeacher: isTeacher),
            ],
          ),
        ),
      ],
    );
  }

  static void _open(BuildContext context, Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }
}

class _ClassAction {
  const _ClassAction(
    this.title,
    this.description,
    this.icon,
    this.onTap, [
    this.featured = false,
  ]);
  final String title;
  final String description;
  final IconData icon;
  final VoidCallback onTap;
  final bool featured;
}

class _FeaturedClassAction extends StatelessWidget {
  const _FeaturedClassAction({required this.action});
  final _ClassAction action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: action.onTap,
        borderRadius: BorderRadius.circular(22),
        child: Ink(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF392475), Color(0xFF5140C9), Color(0xFF087DA8)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned(
                right: -28,
                top: -38,
                child: Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: .07),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: .16),
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Icon(
                            action.icon,
                            color: Colors.white,
                            size: 25,
                          ),
                        ),
                        const SizedBox(width: 11),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: .12),
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: const Text(
                            'YOUR NEXT STEP',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: .7,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 17),
                    Text(
                      action.title,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -.45,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      action.description,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.white.withValues(alpha: .86),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Get started',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(width: 7),
                        const Icon(
                          Icons.arrow_forward_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ClassActionCard extends StatelessWidget {
  const _ClassActionCard({required this.action});
  final _ClassAction action;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: action.onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      colors.primary.withValues(alpha: .18),
                      colors.secondary.withValues(alpha: .11),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(action.icon, color: colors.primary, size: 21),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    action.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    action.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ClassTip extends StatelessWidget {
  const _ClassTip({required this.isTeacher});
  final bool isTeacher;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: .5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(
            isTeacher
                ? Icons.tips_and_updates_outlined
                : Icons.auto_awesome_outlined,
            color: colors.secondary,
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              isTeacher
                  ? 'Publish a class to make it discoverable to students.'
                  : 'Your teacher’s published lessons and updates are available inside each class.',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: colors.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}
