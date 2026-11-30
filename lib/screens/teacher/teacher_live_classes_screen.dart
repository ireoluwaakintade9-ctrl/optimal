import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'schedule_live_class_screen.dart';
import 'live_class_host_screen.dart';

class TeacherLiveClassesScreen extends StatefulWidget {
  const TeacherLiveClassesScreen({super.key});

  @override
  State<TeacherLiveClassesScreen> createState() =>
      _TeacherLiveClassesScreenState();
}

class _TeacherLiveClassesScreenState extends State<TeacherLiveClassesScreen> {
  final TextEditingController _searchController = TextEditingController();

  String _selectedFilter = 'All';

  final List<Map<String, dynamic>> _sessions = [];
  bool _loadingSessions = true;

  final List<String> _filters = ['All', 'Live', 'Scheduled', 'Completed'];

  final List<String> _educationLevels = [
    'Primary',
    'Secondary',
    'College',
    'University',
    'Postgraduate',
    'PhD',
  ];

  final List<String> _languages = [
    'English',
    'French',
    'Chinese',
    'Spanish',
    'Arabic',
    'Portuguese',
    'Russian',
    'Yoruba',
    'Hausa',
    'Igbo',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    _loadSessions();
  }

  Future<void> _loadSessions() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final classes = await FirebaseFirestore.instance
          .collection('classes')
          .where('teacherId', isEqualTo: user.uid)
          .get();
      final sessionSnapshots = await Future.wait(
        classes.docs.map(
          (classDoc) => classDoc.reference
              .collection('live_sessions')
              .get()
              .then((snapshot) => (classId: classDoc.id, snapshot: snapshot)),
        ),
      );
      final sessions = <Map<String, dynamic>>[];
      for (final result in sessionSnapshots) {
        for (final document in result.snapshot.docs) {
          sessions.add(<String, dynamic>{
            ...document.data(),
            'classId': result.classId,
            'sessionPath': document.reference.path,
          });
        }
      }
      sessions.sort((a, b) {
        final aTime = a['createdAt'] is Timestamp
            ? (a['createdAt'] as Timestamp).millisecondsSinceEpoch
            : 0;
        final bTime = b['createdAt'] is Timestamp
            ? (b['createdAt'] as Timestamp).millisecondsSinceEpoch
            : 0;
        return bTime.compareTo(aTime);
      });
      if (!mounted) return;
      setState(() {
        _sessions
          ..clear()
          ..addAll(sessions);
        _loadingSessions = false;
      });
    } catch (error) {
      debugPrint('OPTIMAL live sessions load failed: $error');
      if (mounted) setState(() => _loadingSessions = false);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> get _filteredSessions {
    final query = _searchController.text.trim().toLowerCase();

    return _sessions.where((session) {
      final matchesFilter =
          _selectedFilter == 'All' || session['status'] == _selectedFilter;

      final matchesSearch =
          session['title'].toString().toLowerCase().contains(query) ||
          session['subject'].toString().toLowerCase().contains(query) ||
          session['topic'].toString().toLowerCase().contains(query);

      return matchesFilter && matchesSearch;
    }).toList();
  }

  int _countSessions(String status) {
    return _sessions.where((session) => session['status'] == status).length;
  }

  void _showComingSoon(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$feature will be connected in the next step.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Live Classes')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildWelcomeHeader(theme),
              const SizedBox(height: 24),
              _buildScheduleButton(),
              const SizedBox(height: 28),
              const Text(
                'Session Overview',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 14),
              _buildOverviewCards(),
              const SizedBox(height: 30),
              _buildSessionHeading(),
              const SizedBox(height: 14),
              _buildSearchField(),
              const SizedBox(height: 14),
              _buildFilters(),
              const SizedBox(height: 20),
              _buildSessionList(theme),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWelcomeHeader(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Manage your live classes',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Schedule lessons, manage sessions, and connect with your students.',
          style: theme.textTheme.bodyLarge?.copyWith(
            height: 1.5,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildScheduleButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: FilledButton.icon(
        onPressed: () async {
          final result = await Navigator.push<Map<String, dynamic>>(
            context,
            MaterialPageRoute(
              builder: (context) => const ScheduleLiveClassScreen(),
            ),
          );

          if (result == null || !mounted) return;
          await _saveSession(result);
        },
        icon: const Icon(Icons.add_circle_outline),
        label: const Text(
          'Schedule a Live Class',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Future<void> _saveSession(Map<String, dynamic> session) async {
    final user = FirebaseAuth.instance.currentUser;
    final classId = session['classId']?.toString();
    if (user == null || classId == null || classId.isEmpty) return;
    try {
      final classDoc = await FirebaseFirestore.instance
          .collection('classes')
          .doc(classId)
          .get();
      final reference = FirebaseFirestore.instance
          .collection('classes')
          .doc(classId)
          .collection('live_sessions')
          .doc();
      final savedTeacherName = classDoc.data()?['teacherName']
          ?.toString()
          .trim();
      final saved = <String, dynamic>{
        ...session,
        'teacherId': user.uid,
        'teacherName': savedTeacherName?.isNotEmpty == true
            ? savedTeacherName
            : (user.displayName?.trim().isNotEmpty == true
                  ? user.displayName!.trim()
                  : 'Your teacher'),
        'createdAt': FieldValue.serverTimestamp(),
      };
      await reference.set(saved);
      if (!mounted) return;
      setState(() {
        _sessions.insert(0, <String, dynamic>{
          ...saved,
          'sessionPath': reference.path,
        });
        _selectedFilter = 'All';
        _searchController.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Live class scheduled successfully.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save this session: $error')),
      );
    }
  }

  Widget _buildOverviewCards() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _OverviewCard(
                title: 'Active',
                count: _countSessions('Live'),
                icon: Icons.sensors,
                color: Colors.red,
                onTap: () => _selectFilter('Live'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _OverviewCard(
                title: 'Scheduled',
                count: _countSessions('Scheduled'),
                icon: Icons.calendar_month_outlined,
                color: Colors.blue,
                onTap: () => _selectFilter('Scheduled'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _OverviewCard(
          title: 'Completed Sessions',
          count: _countSessions('Completed'),
          icon: Icons.check_circle_outline,
          color: Colors.green,
          onTap: () => _selectFilter('Completed'),
        ),
      ],
    );
  }

  void _selectFilter(String filter) {
    setState(() {
      _selectedFilter = filter;
    });
  }

  Widget _buildSessionHeading() {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'Your Sessions',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
        ),
        Text('${_filteredSessions.length} sessions'),
      ],
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        hintText: 'Search by title, subject, or topic',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: _searchController.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear search',
                onPressed: () {
                  _searchController.clear();
                  setState(() {});
                },
                icon: const Icon(Icons.close),
              ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  Widget _buildFilters() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _filters.map((filter) {
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(filter),
              selected: _selectedFilter == filter,
              onSelected: (_) => _selectFilter(filter),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildSessionList(ThemeData theme) {
    final sessions = _filteredSessions;

    if (_loadingSessions) {
      return const Padding(
        padding: EdgeInsets.all(28),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (sessions.isEmpty) {
      return Card(
        elevation: 0,
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: SizedBox(
            width: double.infinity,
            child: Column(
              children: [
                Icon(
                  Icons.event_busy_outlined,
                  size: 48,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(height: 12),
                const Text(
                  'No sessions found',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  'Try another filter or search for a different class.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      children: sessions.map((session) {
        return _SessionCard(
          session: session,
          onTap: () => _showSessionDetails(session),
          onAction: () => _handleSessionAction(session),
        );
      }).toList(),
    );
  }

  Future<void> _showSessionDetails(Map<String, dynamic> session) async {
    final isScheduled = session['status'] == 'Scheduled';

    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    session['title'].toString(),
                    style: Theme.of(sheetContext).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  _DetailRow(
                    label: 'Subject',
                    value: session['subject'].toString(),
                  ),
                  _DetailRow(
                    label: 'Topic',
                    value: session['topic'].toString(),
                  ),
                  _DetailRow(
                    label: 'Education level',
                    value: session['level'].toString(),
                  ),
                  _DetailRow(
                    label: 'Language',
                    value: session['language'].toString(),
                  ),
                  _DetailRow(label: 'Date', value: session['date'].toString()),
                  _DetailRow(label: 'Time', value: session['time'].toString()),
                  _DetailRow(
                    label: 'Students',
                    value: session['students'].toString(),
                  ),
                  _DetailRow(
                    label: 'Status',
                    value: session['status'].toString(),
                  ),
                  if ((session['description'] ?? '')
                      .toString()
                      .trim()
                      .isNotEmpty)
                    _DetailRow(
                      label: 'Description',
                      value: session['description'].toString(),
                    ),
                  const SizedBox(height: 20),
                  if (isScheduled) ...[
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () => Navigator.pop(sheetContext, 'start'),
                        icon: const Icon(Icons.play_circle_outline),
                        label: const Text('Start live class'),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () {
                          Navigator.pop(sheetContext, 'edit');
                        },
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Edit Session'),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(sheetContext, 'cancel');
                        },
                        icon: const Icon(Icons.event_busy_outlined),
                        label: const Text('Cancel Session'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.pop(sheetContext);
                      },
                      child: const Text('Close'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    // Wait until the details sheet has closed before opening
    // another route. This avoids overlapping route transitions.
    if (!mounted) return;

    if (action == 'edit') {
      await _editSession(session);
    } else if (action == 'cancel') {
      await _confirmCancelSession(session);
    } else if (action == 'start') {
      await _startSession(session);
    }
  }

  Future<void> _startSession(Map<String, dynamic> session) async {
    final path = session['sessionPath'] as String?;
    try {
      if (path != null) {
        await FirebaseFirestore.instance.doc(path).update({
          'status': 'Live',
          'startedAt': FieldValue.serverTimestamp(),
        });
      }
      if (!mounted) return;
      setState(() => session['status'] = 'Live');
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => LiveClassHostScreen(
            classId: session['classId'].toString(),
            sessionId: (session['sessionPath'] as String).split('/').last,
            title: session['title']?.toString() ?? 'Live class',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not start the live class: $error')),
      );
    }
  }

  Future<void> _editSession(Map<String, dynamic> session) async {
    final formKey = GlobalKey<FormState>();

    final titleController = TextEditingController(
      text: session['title']?.toString() ?? '',
    );
    final subjectController = TextEditingController(
      text: session['subject']?.toString() ?? '',
    );
    final topicController = TextEditingController(
      text: session['topic']?.toString() ?? '',
    );
    final descriptionController = TextEditingController(
      text: session['description']?.toString() ?? '',
    );
    final dateController = TextEditingController(
      text: session['date']?.toString() ?? '',
    );
    final timeController = TextEditingController(
      text: session['time']?.toString() ?? '',
    );

    String level = _educationLevels.contains(session['level'])
        ? session['level'].toString()
        : 'University';

    String language = _languages.contains(session['language'])
        ? session['language'].toString()
        : 'English';

    final updated = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: const Text('Edit Live Session'),
              content: SizedBox(
                width: 500,
                child: Form(
                  key: formKey,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _editTextField(
                          controller: titleController,
                          label: 'Session title',
                        ),
                        _editTextField(
                          controller: subjectController,
                          label: 'Subject',
                        ),
                        _editTextField(
                          controller: topicController,
                          label: 'Topic',
                        ),
                        _editTextField(
                          controller: descriptionController,
                          label: 'Description',
                          maxLines: 3,
                        ),
                        const SizedBox(height: 14),
                        DropdownButtonFormField<String>(
                          initialValue: level,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Education level',
                            border: OutlineInputBorder(),
                          ),
                          items: _educationLevels.map((item) {
                            return DropdownMenuItem(
                              value: item,
                              child: Text(item),
                            );
                          }).toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setDialogState(() => level = value);
                            }
                          },
                        ),
                        const SizedBox(height: 14),
                        DropdownButtonFormField<String>(
                          initialValue: language,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Teaching language',
                            border: OutlineInputBorder(),
                          ),
                          items: _languages.map((item) {
                            return DropdownMenuItem(
                              value: item,
                              child: Text(item),
                            );
                          }).toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setDialogState(() => language = value);
                            }
                          },
                        ),
                        const SizedBox(height: 14),
                        _editTextField(
                          controller: dateController,
                          label: 'Session date',
                          hint: 'e.g. 25/10/2026 or Tomorrow',
                        ),
                        _editTextField(
                          controller: timeController,
                          label: 'Start time',
                          hint: 'e.g. 10:00 AM',
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Discard'),
                ),
                FilledButton(
                  onPressed: () {
                    if (!formKey.currentState!.validate()) return;
                    Navigator.pop(dialogContext, true);
                  },
                  child: const Text('Save Changes'),
                ),
              ],
            );
          },
        );
      },
    );

    if (updated == true && mounted) {
      final changes = <String, dynamic>{
        'title': titleController.text.trim(),
        'subject': subjectController.text.trim(),
        'topic': topicController.text.trim(),
        'description': descriptionController.text.trim(),
        'level': level,
        'language': language,
        'date': dateController.text.trim(),
        'time': timeController.text.trim(),
      };
      final path = session['sessionPath'] as String?;
      try {
        if (path != null) await FirebaseFirestore.instance.doc(path).update(changes);
      } catch (error) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not update the session: $error')));
        return;
      }
      setState(() {
        session.addAll(changes);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Session updated successfully.')),
      );
    }
  }

  Widget _editTextField({
    required TextEditingController controller,
    required String label,
    String? hint,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          border: const OutlineInputBorder(),
        ),
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return 'Please enter $label';
          }
          return null;
        },
      ),
    );
  }

  Future<void> _confirmCancelSession(Map<String, dynamic> session) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Cancel this session?'),
          content: Text(
            'Are you sure you want to cancel '
            '"${session['title']}"?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Keep Session'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Confirm Cancellation'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    final path = session['sessionPath'] as String?;
    try {
      if (path != null) await FirebaseFirestore.instance.doc(path).delete();
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not cancel the session: $error')));
      return;
    }

    setState(() {
      _sessions.remove(session);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Session cancelled successfully.')),
    );
  }

  void _handleSessionAction(Map<String, dynamic> session) {
    final status = session['status'].toString();

    if (status == 'Live') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => LiveClassHostScreen(
            classId: session['classId'].toString(),
            sessionId: (session['sessionPath'] as String).split('/').last,
            title: session['title']?.toString() ?? 'Live class',
          ),
        ),
      );
    } else {
      _showSessionDetails(session);
    }
  }
}

class _OverviewCard extends StatelessWidget {
  final String title;
  final int count;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _OverviewCard({
    required this.title,
    required this.count,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 28, color: color),
              const SizedBox(height: 14),
              Text(
                '$count',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                title,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SessionCard extends StatelessWidget {
  final Map<String, dynamic> session;
  final VoidCallback onTap;
  final VoidCallback onAction;

  const _SessionCard({
    required this.session,
    required this.onTap,
    required this.onAction,
  });

  Color _statusColor(String status) {
    switch (status) {
      case 'Live':
        return Colors.red;
      case 'Scheduled':
        return Colors.blue;
      case 'Completed':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  IconData _statusIcon(String status) {
    switch (status) {
      case 'Live':
        return Icons.sensors;
      case 'Scheduled':
        return Icons.calendar_today_outlined;
      case 'Completed':
        return Icons.check_circle_outline;
      default:
        return Icons.event_outlined;
    }
  }

  String _actionLabel(String status) {
    switch (status) {
      case 'Live':
        return 'Enter Host';
      case 'Scheduled':
        return 'Manage';
      case 'Completed':
        return 'Details';
      default:
        return 'View';
    }
  }

  IconData _actionIcon(String status) {
    switch (status) {
      case 'Live':
        return Icons.video_call_outlined;
      case 'Scheduled':
        return Icons.settings_outlined;
      case 'Completed':
        return Icons.visibility_outlined;
      default:
        return Icons.open_in_new;
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = session['status'].toString();
    final color = _statusColor(status);

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 14),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(_statusIcon(status), color: color, size: 25),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          session['title'].toString(),
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '${session['subject']} • ${session['topic']}',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 9),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            status,
                            style: TextStyle(
                              color: color,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(height: 1),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.calendar_month_outlined, size: 18),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${session['date']} • ${session['time']}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                  if (status == 'Live') ...[
                    const Icon(Icons.people_outline, size: 18),
                    const SizedBox(width: 4),
                    Text('${session['students']}'),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: onAction,
                  icon: Icon(_actionIcon(status)),
                  label: Text(_actionLabel(status)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
