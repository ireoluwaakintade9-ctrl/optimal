import 'package:flutter/material.dart';

import 'live_class_session_screen.dart';

class LiveClassesScreen extends StatefulWidget {
  const LiveClassesScreen({super.key});

  @override
  State<LiveClassesScreen> createState() => _LiveClassesScreenState();
}

class _LiveClassesScreenState extends State<LiveClassesScreen> {
  final TextEditingController _searchController = TextEditingController();

  final List<Map<String, String>> liveClasses = [
    {
      'title': 'Senior Secondary Mathematics',
      'teacher': 'Mrs. Grace',
      'subject': 'Mathematics',
      'topic': 'Algebra',
      'level': 'Secondary',
      'language': 'English',
      'students': '42 students',
      'time': 'Live now',
    },
    {
      'title': 'Introduction to Programming',
      'teacher': 'Mr. Daniel',
      'subject': 'Computer Science',
      'topic': 'Programming Fundamentals',
      'level': 'University',
      'language': 'English',
      'students': '28 students',
      'time': 'Live now',
    },
    {
      'title': 'French Conversation Practice',
      'teacher': 'Mme. Sophie',
      'subject': 'French',
      'topic': 'Conversation',
      'level': 'Secondary',
      'language': 'French',
      'students': '19 students',
      'time': 'Starts in 15 min',
    },
    {
      'title': 'Fundamentals of Biology',
      'teacher': 'Dr. Michael',
      'subject': 'Biology',
      'topic': 'Cell Biology',
      'level': 'University',
      'language': 'English',
      'students': '31 students',
      'time': 'Starts in 30 min',
    },
  ];

  String selectedFilter = 'All';
  String searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filters = [
      'All',
      'Secondary',
      'College',
      'University',
      'Postgraduate',
    ];

    final filteredClasses = liveClasses.where((classItem) {
      final matchesLevel =
          selectedFilter == 'All' || classItem['level'] == selectedFilter;

      final query = searchQuery.trim().toLowerCase();

      final matchesSearch =
          query.isEmpty ||
          classItem['title']!.toLowerCase().contains(query) ||
          classItem['teacher']!.toLowerCase().contains(query) ||
          classItem['subject']!.toLowerCase().contains(query) ||
          classItem['topic']!.toLowerCase().contains(query) ||
          classItem['level']!.toLowerCase().contains(query) ||
          classItem['language']!.toLowerCase().contains(query);

      return matchesLevel && matchesSearch;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Live Classes')),
      body: Column(
        children: [
          _buildHeader(context),
          _buildSearchField(context),
          _buildFilters(context, filters),
          Expanded(
            child: filteredClasses.isEmpty
                ? _buildEmptyState(context)
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
                    itemCount: filteredClasses.length,
                    itemBuilder: (context, index) {
                      return _buildLiveClassCard(
                        context,
                        filteredClasses[index],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Learn in real time',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Find and join live educational sessions with teachers and other students.',
            style: theme.textTheme.bodyLarge?.copyWith(height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      child: TextField(
        controller: _searchController,
        onChanged: (value) {
          setState(() {
            searchQuery = value;
          });
        },
        decoration: InputDecoration(
          hintText: 'Search live classes, teachers, subjects or topics...',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();

                    setState(() {
                      searchQuery = '';
                    });
                  },
                )
              : null,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
    );
  }

  Widget _buildFilters(BuildContext context, List<String> filters) {
    return SizedBox(
      height: 55,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        scrollDirection: Axis.horizontal,
        itemCount: filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final filter = filters[index];
          final selected = selectedFilter == filter;

          return ChoiceChip(
            label: Text(filter),
            selected: selected,
            onSelected: (_) {
              setState(() {
                selectedFilter = filter;
              });
            },
          );
        },
      ),
    );
  }

  Widget _buildLiveClassCard(
    BuildContext context,
    Map<String, String> classItem,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final isLive = classItem['time'] == 'Live now';

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 14),
      child: InkWell(
        onTap: () {
          _openLiveClass(context, classItem);
        },
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: colorScheme.primary.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.live_tv_outlined,
                      color: colorScheme.primary,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      classItem['title']!,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (isLive)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.errorContainer,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'LIVE',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onErrorContainer,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 16),

              Text(
                classItem['teacher']!,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 6),

              Text(
                '${classItem['subject']} • ${classItem['topic']}',
                style: theme.textTheme.bodyMedium,
              ),

              const SizedBox(height: 5),

              Text(classItem['level']!, style: theme.textTheme.bodyMedium),

              const SizedBox(height: 12),

              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _infoChip(
                    context,
                    Icons.language_outlined,
                    classItem['language']!,
                  ),
                  _infoChip(
                    context,
                    Icons.people_outline,
                    classItem['students']!,
                  ),
                ],
              ),

              const SizedBox(height: 16),

              Row(
                children: [
                  Icon(
                    isLive ? Icons.circle : Icons.schedule_outlined,
                    size: 15,
                    color: isLive ? colorScheme.error : colorScheme.primary,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      classItem['time']!,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: isLive ? colorScheme.error : colorScheme.primary,
                      ),
                    ),
                  ),
                  FilledButton(
                    onPressed: () {
                      _openLiveClass(context, classItem);
                    },
                    child: Text(isLive ? 'Join Class' : 'View Class'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoChip(BuildContext context, IconData icon, String text) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [Icon(icon, size: 16), const SizedBox(width: 5), Text(text)],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final theme = Theme.of(context);

    final hasSearch = searchQuery.trim().isNotEmpty;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off_outlined,
              size: 60,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              hasSearch ? 'No live classes found' : 'No live classes available',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              hasSearch
                  ? 'Try another class name, teacher, subject, topic, or education level.'
                  : 'Try selecting another education level.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  void _openLiveClass(BuildContext context, Map<String, String> classItem) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => LiveClassSessionScreen(
          title: classItem['title']!,
          teacher: classItem['teacher']!,
          subject: classItem['subject']!,
          topic: classItem['topic']!,
          level: classItem['level']!,
          language: classItem['language']!,
          students: classItem['students']!,
        ),
      ),
    );
  }
}
