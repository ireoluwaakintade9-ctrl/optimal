import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ScheduleLiveClassScreen extends StatefulWidget {
  const ScheduleLiveClassScreen({super.key});

  @override
  State<ScheduleLiveClassScreen> createState() =>
      _ScheduleLiveClassScreenState();
}

class _ScheduleLiveClassScreenState extends State<ScheduleLiveClassScreen> {
  final _formKey = GlobalKey<FormState>();

  final _titleController = TextEditingController();
  final _subjectController = TextEditingController();
  final _topicController = TextEditingController();
  final _descriptionController = TextEditingController();

  String _classSource = 'New live session';
  String? _educationLevel;
  String? _language;

  DateTime? _sessionDate;
  TimeOfDay? _sessionTime;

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

  List<Map<String, dynamic>> _existingClasses = const [];
  bool _loadingClasses = true;

  String? _selectedExistingClass;

  @override
  void initState() {
    super.initState();
    _loadTeacherClasses();
  }

  Future<void> _loadTeacherClasses() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('classes')
          .where('teacherId', isEqualTo: user.uid)
          .get();
      if (!mounted) return;
      setState(() {
        _existingClasses = snapshot.docs
            .map((doc) => <String, dynamic>{...doc.data(), 'classId': doc.id})
            .toList();
        _loadingClasses = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingClasses = false);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _subjectController.dispose();
    _topicController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _selectExistingClass(String? classId) {
    if (classId == null) return;

    final selected = _existingClasses.firstWhere(
      (item) => item['classId'] == classId,
    );

    setState(() {
      _selectedExistingClass = classId;

      _titleController.text = selected['title']?.toString() ?? '';
      _subjectController.text = selected['subject']?.toString() ?? '';
      _topicController.text = selected['topic']?.toString() ?? '';
      _educationLevel = selected['educationLevel']?.toString();
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();

    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _sessionDate ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 5),
    );

    if (selectedDate != null && mounted) {
      setState(() {
        _sessionDate = selectedDate;
      });
    }
  }

  Future<void> _pickTime() async {
    final selectedTime = await showTimePicker(
      context: context,
      initialTime: _sessionTime ?? TimeOfDay.now(),
    );

    if (selectedTime != null && mounted) {
      setState(() {
        _sessionTime = selectedTime;
      });
    }
  }

  void _scheduleSession() {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedExistingClass == null) {
      _showMessage('Choose the class whose students should receive this session.');
      return;
    }

    if (_educationLevel == null) {
      _showMessage('Please select an education level.');
      return;
    }

    if (_language == null) {
      _showMessage('Please select the teaching language.');
      return;
    }

    if (_sessionDate == null) {
      _showMessage('Please select the session date.');
      return;
    }

    if (_sessionTime == null) {
      _showMessage('Please select the session start time.');
      return;
    }

    final session = <String, dynamic>{
      'title': _titleController.text.trim(),
      'subject': _subjectController.text.trim(),
      'topic': _topicController.text.trim(),
      'description': _descriptionController.text.trim(),
      'level': _educationLevel!,
      'language': _language!,
      'date':
          '${_sessionDate!.day.toString().padLeft(2, '0')}/'
          '${_sessionDate!.month.toString().padLeft(2, '0')}/'
          '${_sessionDate!.year}',
      'time': _sessionTime!.format(context),
      'students': 0,
      'status': 'Scheduled',
      'source': _classSource,
      'classId': _selectedExistingClass,
    };

    Navigator.pop(context, session);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Schedule Live Class')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Plan your live lesson',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Set up a live educational session for your students.',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 28),

                _sectionTitle('Choose a class source'),
                const SizedBox(height: 12),

                RadioGroup<String>(
                  groupValue: _classSource,
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => _classSource = value);
                  },
                  child: const Column(
                    children: [
                      RadioListTile<String>(
                        value: 'Existing class',
                        title: Text('Use an existing class'),
                        subtitle: Text(
                          'Reuse details from a class you have created.',
                        ),
                        contentPadding: EdgeInsets.zero,
                      ),
                      RadioListTile<String>(
                        value: 'New live session',
                        title: Text('Create a new live session'),
                        subtitle: Text('Enter details for a new live lesson.'),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ],
                  ),
                ),

                if (_classSource.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedExistingClass,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Class for this live session',
                      prefixIcon: Icon(Icons.library_books_outlined),
                      border: OutlineInputBorder(),
                    ),
                    items: _existingClasses.map((item) {
                      return DropdownMenuItem<String>(
                        value: item['classId']?.toString(),
                        child: Text(
                          item['title']?.toString() ?? 'Class',
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: _selectExistingClass,
                    validator: (value) {
                      if (value == null) {
                        return 'Please select a class';
                      }
                      return null;
                    },
                  ),
                  if (_loadingClasses) ...[
                    const SizedBox(height: 8),
                    const LinearProgressIndicator(),
                  ] else if (_existingClasses.isEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Create a class first, then return here to schedule a live session for its students.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ],

                const SizedBox(height: 28),
                _sectionTitle('Session information'),
                const SizedBox(height: 16),

                _textField(
                  controller: _titleController,
                  label: 'Session title',
                  hint: 'e.g. Introduction to Algorithms',
                  icon: Icons.title,
                ),

                const SizedBox(height: 16),

                _textField(
                  controller: _subjectController,
                  label: 'Subject',
                  hint: 'e.g. Computer Science',
                  icon: Icons.menu_book_outlined,
                ),

                const SizedBox(height: 16),

                _textField(
                  controller: _topicController,
                  label: 'Topic',
                  hint: 'e.g. Sorting Algorithms',
                  icon: Icons.topic_outlined,
                ),

                const SizedBox(height: 16),

                DropdownButtonFormField<String>(
                  initialValue: _educationLevel,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Education level',
                    prefixIcon: Icon(Icons.school_outlined),
                    border: OutlineInputBorder(),
                  ),
                  items: _educationLevels.map((level) {
                    return DropdownMenuItem<String>(
                      value: level,
                      child: Text(level),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _educationLevel = value;
                    });
                  },
                  validator: (value) {
                    if (value == null) {
                      return 'Please select an education level';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                DropdownButtonFormField<String>(
                  initialValue: _language,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Teaching language',
                    prefixIcon: Icon(Icons.language_outlined),
                    border: OutlineInputBorder(),
                  ),
                  items: _languages.map((language) {
                    return DropdownMenuItem<String>(
                      value: language,
                      child: Text(language),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _language = value;
                    });
                  },
                  validator: (value) {
                    if (value == null) {
                      return 'Please select the teaching language';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                TextFormField(
                  controller: _descriptionController,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    hintText: 'Explain what students will learn...',
                    prefixIcon: Icon(Icons.description_outlined),
                    border: OutlineInputBorder(),
                    alignLabelWithHint: true,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter a session description';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 28),
                _sectionTitle('Date and time'),
                const SizedBox(height: 12),

                _pickerTile(
                  icon: Icons.calendar_month_outlined,
                  title: 'Session date',
                  value: _sessionDate == null
                      ? 'Choose a date'
                      : '${_sessionDate!.day.toString().padLeft(2, '0')}/'
                            '${_sessionDate!.month.toString().padLeft(2, '0')}/'
                            '${_sessionDate!.year}',
                  onTap: _pickDate,
                ),

                const SizedBox(height: 12),

                _pickerTile(
                  icon: Icons.access_time_outlined,
                  title: 'Start time',
                  value: _sessionTime == null
                      ? 'Choose a start time'
                      : _sessionTime!.format(context),
                  onTap: _pickTime,
                ),

                const SizedBox(height: 32),

                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: FilledButton.icon(
                    onPressed: _scheduleSession,
                    icon: const Icon(Icons.calendar_month_outlined),
                    label: const Text(
                      'Schedule Live Class',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
    );
  }

  Widget _textField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
  }) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
        border: const OutlineInputBorder(),
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Please enter $label';
        }
        return null;
      },
    );
  }

  Widget _pickerTile({
    required IconData icon,
    required String title,
    required String value,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 0,
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(value),
        trailing: const Icon(Icons.chevron_right),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        onTap: onTap,
      ),
    );
  }
}
