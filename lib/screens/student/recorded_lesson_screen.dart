import 'package:flutter/material.dart';

class RecordedLessonScreen extends StatefulWidget {
  final String classTitle;
  final String teacher;
  final String subject;
  final String level;
  final String lessonTitle;
  final String duration;
  final int lessonNumber;
  final int totalLessons;

  const RecordedLessonScreen({
    super.key,
    required this.classTitle,
    required this.teacher,
    required this.subject,
    required this.level,
    required this.lessonTitle,
    required this.duration,
    required this.lessonNumber,
    required this.totalLessons,
  });

  @override
  State<RecordedLessonScreen> createState() => _RecordedLessonScreenState();
}

class _RecordedLessonScreenState extends State<RecordedLessonScreen> {
  bool _isPlaying = false;
  bool _isLiked = false;
  bool _isSaved = false;

  final List<Map<String, String>> _questions = [];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final progress = widget.lessonNumber / widget.totalLessons;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Recorded Lesson'),
        actions: [
          IconButton(
            tooltip: _isSaved ? 'Saved' : 'Save lesson',
            icon: Icon(_isSaved ? Icons.bookmark : Icons.bookmark_border),
            onPressed: () {
              setState(() {
                _isSaved = !_isSaved;
              });
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildVideoPlayer(context),

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.lessonTitle,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    widget.classTitle,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Row(
                    children: [
                      Icon(
                        Icons.person_outline,
                        size: 18,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 6),
                      Text(widget.teacher),
                      const SizedBox(width: 16),
                      Icon(
                        Icons.access_time_outlined,
                        size: 18,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 6),
                      Text(widget.duration),
                    ],
                  ),

                  const SizedBox(height: 18),

                  Row(
                    children: [
                      _buildActionButton(
                        context,
                        icon: _isLiked
                            ? Icons.thumb_up
                            : Icons.thumb_up_outlined,
                        label: 'Like',
                        active: _isLiked,
                        onTap: () {
                          setState(() {
                            _isLiked = !_isLiked;
                          });
                        },
                      ),
                      const SizedBox(width: 10),
                      _buildActionButton(
                        context,
                        icon: _isSaved ? Icons.bookmark : Icons.bookmark_border,
                        label: 'Save',
                        active: _isSaved,
                        onTap: () {
                          setState(() {
                            _isSaved = !_isSaved;
                          });
                        },
                      ),
                    ],
                  ),

                  const SizedBox(height: 28),

                  _buildSectionTitle(context, 'About this lesson'),

                  const SizedBox(height: 10),

                  Text(
                    'This lesson is part of ${widget.classTitle}. '
                    'Watch the lesson carefully, review the key concepts, '
                    'and ask the teacher whenever you need clarification.',
                    style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
                  ),

                  const SizedBox(height: 28),

                  _buildProgressCard(context, progress),

                  const SizedBox(height: 28),

                  _buildSectionTitle(context, 'Questions & Answers'),

                  const SizedBox(height: 6),

                  Text(
                    'Ask your teacher a question specifically about this lesson.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),

                  const SizedBox(height: 16),

                  _buildAskTeacherButton(context),

                  const SizedBox(height: 20),

                  if (_questions.isEmpty)
                    _buildEmptyQuestions(context)
                  else
                    _buildQuestions(context),

                  const SizedBox(height: 30),

                  _buildNextLessonButton(context),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVideoPlayer(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Container(
        color: Colors.black,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.video_library_outlined,
                  color: Colors.white.withValues(alpha: 0.65),
                  size: 54,
                ),
                const SizedBox(height: 10),
                Text(
                  'Video player',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.75),
                    fontSize: 16,
                  ),
                ),
              ],
            ),

            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.85),
                    ],
                  ),
                ),
                child: Column(
                  children: [
                    LinearProgressIndicator(
                      value: _isPlaying ? 0.35 : 0.15,
                      backgroundColor: Colors.white24,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          _isPlaying ? Icons.pause : Icons.play_arrow,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          widget.duration,
                          style: const TextStyle(color: Colors.white),
                        ),
                        const Spacer(),
                        const Icon(Icons.fullscreen, color: Colors.white),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  setState(() {
                    _isPlaying = !_isPlaying;
                  });
                },
                customBorder: const CircleBorder(),
                child: Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withValues(alpha: 0.90),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _isPlaying ? Icons.pause : Icons.play_arrow,
                    color: colorScheme.onPrimary,
                    size: 38,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: active ? colorScheme.primary : null,
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleLarge
          ?.copyWith(fontWeight: FontWeight.bold),
    );
  }

  Widget _buildProgressCard(BuildContext context, double progress) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.school_outlined, color: colorScheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Class Progress',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  '${widget.lessonNumber}/${widget.totalLessons}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              borderRadius: BorderRadius.circular(10),
            ),

            const SizedBox(height: 8),

            Text(
              '${(progress * 100).round()}% of lessons completed',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAskTeacherButton(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: _showAskTeacherDialog,
        icon: const Icon(Icons.question_answer_outlined),
        label: const Text('Ask Teacher'),
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 15),
        ),
      ),
    );
  }

  Widget _buildEmptyQuestions(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        children: [
          Icon(
            Icons.forum_outlined,
            size: 42,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: 10),
          Text(
            'No questions yet',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Be the first student to ask a question about this lesson.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }

  Widget _buildQuestions(BuildContext context) {
    return Column(
      children: [
        for (int i = 0; i < _questions.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: _buildQuestionCard(context, _questions[i], i),
          ),
      ],
    );
  }

  Widget _buildQuestionCard(
    BuildContext context,
    Map<String, String> question,
    int index,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: colorScheme.primary.withValues(alpha: 0.12),
                  child: Icon(Icons.person_outline, color: colorScheme.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'You',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        question['time'] ?? 'Just now',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            Text(
              question['question'] ?? '',
              style: theme.textTheme.bodyLarge?.copyWith(height: 1.45),
            ),

            const SizedBox(height: 18),

            const Divider(),

            const SizedBox(height: 14),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: colorScheme.secondaryContainer,
                  child: Icon(
                    Icons.school_outlined,
                    color: colorScheme.onSecondaryContainer,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.teacher,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Teacher',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.55,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                question['answer'] ?? '',
                style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
              ),
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                Icon(Icons.check_circle, size: 17, color: colorScheme.primary),
                const SizedBox(width: 6),
                Text(
                  'Answered',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNextLessonButton(BuildContext context) {
    final bool hasNextLesson = widget.lessonNumber < widget.totalLessons;

    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: hasNextLesson
            ? () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Next lesson navigation will be connected next.',
                    ),
                  ),
                );
              }
            : null,
        icon: const Icon(Icons.arrow_forward),
        label: Text(hasNextLesson ? 'Next Lesson' : 'Course Completed'),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 15),
        ),
      ),
    );
  }

  void _showAskTeacherDialog() {
    final controller = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Ask Your Teacher'),
          content: TextField(
            controller: controller,
            autofocus: true,
            maxLines: 5,
            textInputAction: TextInputAction.newline,
            decoration: const InputDecoration(
              hintText: 'Type your question about this lesson...',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final question = controller.text.trim();

                if (question.isEmpty) {
                  return;
                }

                setState(() {
                  _questions.add({
                    'question': question,
                    'time': 'Just now',
                    'answer':
                        'Thanks for your question. '
                        'Let’s look at this concept carefully. '
                        'For this demo, your teacher has reviewed '
                        'the question and provided an explanation '
                        'based on this lesson.',
                  });
                });

                Navigator.pop(dialogContext);

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Your question has been sent to the teacher.',
                    ),
                  ),
                );
              },
              child: const Text('Send'),
            ),
          ],
        );
      },
    );
  }
}
