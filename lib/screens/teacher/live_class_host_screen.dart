import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class LiveClassHostScreen extends StatefulWidget {
  const LiveClassHostScreen({
    super.key,
    this.classId = '',
    this.sessionId = '',
    this.title = 'Live class',
  });
  final String classId;
  final String sessionId;
  final String title;

  @override
  State<LiveClassHostScreen> createState() => _LiveClassHostScreenState();
}

class _LiveClassHostScreenState extends State<LiveClassHostScreen> {
  bool questionsOpen = false;

  final List<Map<String, String>> raisedHands = [
    {'name': 'David', 'reason': 'Wants to ask a question'},
    {'name': 'Sarah', 'reason': 'Needs clarification'},
    {'name': 'Michael', 'reason': 'Wants to contribute'},
  ];

  final List<Map<String, String>> studentQuestions = [
    {
      'name': 'David',
      'question': 'Can you explain this concept again?',
      'status': 'Awaiting response',
    },
    {
      'name': 'Sarah',
      'question': 'Can you give us another example?',
      'status': 'Awaiting response',
    },
  ];

  void _allowStudent(int index) {
    final student = raisedHands[index]['name']!;

    setState(() {
      raisedHands.removeAt(index);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$student has been allowed to participate.')),
    );
  }

  void _declineStudent(int index) {
    final student = raisedHands[index]['name']!;

    setState(() {
      raisedHands.removeAt(index);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$student’s request has been declined.')),
    );
  }

  Future<void> _toggleQuestions() async {
    final nextValue = !questionsOpen;
    try {
      if (widget.classId.isNotEmpty && widget.sessionId.isNotEmpty) {
        await FirebaseFirestore.instance
            .collection('classes')
            .doc(widget.classId)
            .collection('live_sessions')
            .doc(widget.sessionId)
            .update({'questionsOpen': nextValue});
      }
      if (mounted) setState(() => questionsOpen = nextValue);
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not update Q&A: $error')));
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          questionsOpen
              ? 'Students can now submit questions.'
              : 'Student questions have been closed.',
        ),
      ),
    );
  }

  void _markAnswered(int index) {
    setState(() {
      studentQuestions[index]['status'] = 'Answered';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Teacher Live Session'),
        actions: [
          IconButton(
            tooltip: 'End session',
            icon: const Icon(Icons.call_end),
            onPressed: () {
              _confirmEndSession(context);
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSessionHeader(theme),

            const SizedBox(height: 20),

            _buildVideoArea(),

            const SizedBox(height: 24),

            _buildQnaControls(),

            const SizedBox(height: 24),

            if (widget.classId.isNotEmpty && widget.sessionId.isNotEmpty)
              _buildLiveActivity()
            else ...[
              _buildRaisedHandsSection(),
              const SizedBox(height: 24),
              _buildQuestionsSection(),
            ],

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildSessionHeader(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.title,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Manage your live lesson, student participation, and questions.',
          style: theme.textTheme.bodyLarge?.copyWith(height: 1.4),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _statusChip(
              icon: Icons.circle,
              label: 'LIVE SESSION',
              color: Colors.red,
            ),
            _statusChip(
              icon: Icons.people_outline,
              label: '28 participants',
              color: theme.colorScheme.primary,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildVideoArea() {
    return Container(
      width: double.infinity,
      height: 250,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF171241), Color(0xFF071D30), Color(0xFF1D1453)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFF79E9FA).withValues(alpha: .38)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6350E8).withValues(alpha: .25),
            blurRadius: 30,
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: 16,
            left: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFFF4166).withValues(alpha: .16),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFFF6B86).withValues(alpha: .55)),
              ),
              child: const Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.sensors_rounded, size: 14, color: Color(0xFFFF6B86)),
                SizedBox(width: 5),
                Text('YOU ARE LIVE', style: TextStyle(color: Color(0xFFFFA1B0), fontWeight: FontWeight.w900, fontSize: 10, letterSpacing: .7)),
              ]),
            ),
          ),
          const Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              CircleAvatar(radius: 39, backgroundColor: Color(0xFF6C4EFF), child: Icon(Icons.videocam_rounded, color: Colors.white, size: 37)),
              SizedBox(height: 14),
              Text('Your live learning studio', style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900)),
              SizedBox(height: 6),
              Text('Streaming will connect here when enabled.', style: TextStyle(color: Color(0xFFCAC6E4))),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _buildQnaControls() {
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Live Q&A Controls',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            Text(
              questionsOpen
                  ? 'Q&A is open. Students may submit questions.'
                  : 'Q&A is closed. Students cannot submit questions.',
              style: theme.textTheme.bodyMedium,
            ),

            const SizedBox(height: 16),

            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _toggleQuestions,
                icon: Icon(
                  questionsOpen ? Icons.lock_outline : Icons.lock_open_outlined,
                ),
                label: Text(
                  questionsOpen ? 'Close Q&A' : 'Open Q&A for Students',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLiveActivity() {
    final session = FirebaseFirestore.instance
        .collection('classes')
        .doc(widget.classId)
        .collection('live_sessions')
        .doc(widget.sessionId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Raised hands', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
        const SizedBox(height: 10),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: session.collection('raised_hands').orderBy('raisedAt').snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            final hands = snapshot.data!.docs;
            if (hands.isEmpty) return _emptyMessage('No raised hands', 'Students who raise a hand will appear here.');
            return Column(children: hands.map((hand) {
              final data = hand.data();
              final name = data['studentName']?.toString() ?? 'Student';
              return Card(margin: const EdgeInsets.only(bottom: 10), child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.pan_tool_outlined)),
                title: Text(name, style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: const Text('Would like to participate'),
                trailing: TextButton(onPressed: () => hand.reference.delete(), child: const Text('Clear')),
              ));
            }).toList());
          },
        ),
        const SizedBox(height: 24),
        Text('Student questions', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
        const SizedBox(height: 10),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: session.collection('questions').orderBy('createdAt', descending: true).snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            final questions = snapshot.data!.docs;
            if (questions.isEmpty) return _emptyMessage('No questions yet', 'Open Q&A and questions from students will appear here.');
            return Column(children: questions.map((question) {
              final data = question.data();
              final answered = data['status'] == 'Answered';
              return Card(margin: const EdgeInsets.only(bottom: 10), child: Padding(padding: const EdgeInsets.all(15), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(data['studentName']?.toString() ?? 'Student', style: const TextStyle(fontWeight: FontWeight.w900)),
                const SizedBox(height: 7), Text(data['question']?.toString() ?? ''), const SizedBox(height: 8),
                Row(children: [Text(answered ? 'Answered' : 'Awaiting response', style: TextStyle(color: answered ? Colors.green : Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w700)), const Spacer(), if (!answered) TextButton.icon(onPressed: () => question.reference.update({'status': 'Answered'}), icon: const Icon(Icons.check_circle_outline), label: const Text('Mark answered'))]),
              ])));
            }).toList());
          },
        ),
      ],
    );
  }

  Widget _buildRaisedHandsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Raised Hands',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ),
            _countBadge(raisedHands.length),
          ],
        ),

        const SizedBox(height: 8),

        const Text(
          'Review each request before allowing a student to participate.',
        ),

        const SizedBox(height: 14),

        if (raisedHands.isEmpty)
          _emptyMessage('No pending requests', 'New requests will appear here.')
        else
          ...List.generate(raisedHands.length, (index) {
            final student = raisedHands[index];

            return Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const CircleAvatar(child: Icon(Icons.person_outline)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                student['name']!,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(student['reason']!),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              _declineStudent(index);
                            },
                            child: const Text('Decline'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton(
                            onPressed: () {
                              _allowStudent(index);
                            },
                            child: const Text('Allow'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildQuestionsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Student Questions',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ),
            _countBadge(
              studentQuestions
                  .where(
                    (question) => question['status'] == 'Awaiting response',
                  )
                  .length,
            ),
          ],
        ),

        const SizedBox(height: 8),

        const Text(
          'Review questions and mark them as answered after responding.',
        ),

        const SizedBox(height: 14),

        if (studentQuestions.isEmpty)
          _emptyMessage(
            'No questions yet',
            'Student questions will appear here.',
          )
        else
          ...List.generate(studentQuestions.length, (index) {
            final question = studentQuestions[index];
            final answered = question['status'] == 'Answered';

            return Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.help_outline),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            question['name']!,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        if (answered)
                          const Icon(
                            Icons.check_circle_outline,
                            color: Colors.green,
                          ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    Text(question['question']!),

                    const SizedBox(height: 12),

                    Text(
                      question['status']!,
                      style: TextStyle(
                        color: answered
                            ? Colors.green
                            : Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    if (!answered) ...[
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () {
                            _markAnswered(index);
                          },
                          icon: const Icon(Icons.check_circle_outline),
                          label: const Text('Mark Answered'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _statusChip({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 7),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _countBadge(int count) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        '$count',
        style: TextStyle(
          color: Theme.of(context).colorScheme.onPrimaryContainer,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _emptyMessage(String title, String description) {
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            children: [
              const Icon(Icons.hourglass_empty, size: 36),
              const SizedBox(height: 10),
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 5),
              Text(description, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmEndSession(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('End live session?'),
          content: const Text('Are you sure you want to leave this session?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                Navigator.pop(context);
              },
              child: const Text('Leave Session'),
            ),
          ],
        );
      },
    );
  }
}
