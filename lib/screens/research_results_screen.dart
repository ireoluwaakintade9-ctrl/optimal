import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../models/research_project.dart';
import '../services/research_collection_service.dart';
import 'research_export_screen.dart';

class ResearchResultsScreen extends StatelessWidget {
  const ResearchResultsScreen({super.key, required this.project});

  final ResearchProject project;

  @override
  Widget build(BuildContext context) {
    if (project.publicStudyCode.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Results analysis')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(28),
            child: Text(
              'Open response collection first. Results will appear here as participants submit the questionnaire.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final service = ResearchCollectionService();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Results analysis'),
        actions: [
          IconButton(
            tooltip: 'Export results',
            icon: const Icon(Icons.ios_share_outlined),
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => ResearchExportScreen(project: project),
              ),
            ),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: service.watchResponses(project.publicStudyCode),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Could not load research results.'),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final responses = snapshot.data!.docs
              .map((document) => document.data())
              .toList(growable: false);
          return _ResultsBody(project: project, responses: responses);
        },
      ),
    );
  }
}

class _ResultsBody extends StatelessWidget {
  const _ResultsBody({required this.project, required this.responses});

  final ResearchProject project;
  final List<Map<String, dynamic>> responses;

  int _score(String value) => switch (value) {
    'Strongly disagree' => 1,
    'Disagree' => 2,
    'Neutral' => 3,
    'Agree' => 4,
    'Strongly agree' => 5,
    _ => 0,
  };

  double _average(String field) {
    if (responses.isEmpty) return 0;
    final scores = responses
        .map((response) => _score(response[field] as String? ?? ''))
        .where((score) => score > 0)
        .toList(growable: false);
    if (scores.isEmpty) return 0;
    return scores.reduce((total, score) => total + score) / scores.length;
  }

  int _countFrequency(Set<String> values) => responses
      .where((response) => values.contains(response['frequency']))
      .length;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const frequencies = ['Daily', 'Weekly', 'Monthly', 'Rarely', 'Never'];
    final counts = {
      for (final frequency in frequencies)
        frequency: responses
            .where((response) => response['frequency'] == frequency)
            .length,
    };
    final weeklyOrMore = _countFrequency({'Daily', 'Weekly'});
    final planning = _average('planningSupport');
    final understanding = _average('understandingSupport');
    final experiences = responses
        .map((response) => response['experience'] as String? ?? '')
        .where((experience) => experience.trim().isNotEmpty)
        .take(3)
        .toList(growable: false);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 30),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF211C4A), Color(0xFF163D5B)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'RESEARCH STUDIO · ANALYSIS',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: const Color(0xFF75E8F2),
                  fontWeight: FontWeight.w900,
                  letterSpacing: .55,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                project.title,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontSize: 23,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                '${responses.length} anonymous response${responses.length == 1 ? '' : 's'} received',
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _StatusChip(icon: Icons.school_outlined, label: project.title),
            const _StatusChip(
              icon: Icons.circle,
              label: 'Collection active',
              active: true,
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
          decoration: BoxDecoration(
            color: const Color(0xFF371333),
            borderRadius: BorderRadius.circular(15),
            border: const Border(
              left: BorderSide(color: Color(0xFFF287B9), width: 4),
            ),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.verified_user_outlined, color: Color(0xFFF287B9)),
              SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Supervisor review required'),
                    SizedBox(height: 3),
                    Text(
                      'Interpret descriptive patterns carefully and confirm conclusions with your supervisor before reporting them.',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                label: 'TOTAL',
                value: '${responses.length}',
                detail: 'responses',
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: _MetricCard(
                label: 'WEEKLY+',
                value: responses.isEmpty
                    ? '—'
                    : '${(weeklyOrMore / responses.length * 100).round()}%',
                detail: 'AI use',
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: _MetricCard(
                label: 'UNDERSTANDING',
                value: understanding == 0
                    ? '—'
                    : understanding.toStringAsFixed(1),
                detail: 'out of 5',
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        _SectionTitle(
          title: 'Frequency of AI tool use',
          subtitle: 'Self-reported participant patterns',
        ),
        const SizedBox(height: 9),
        _Panel(
          child: responses.isEmpty
              ? const _EmptyAnalysis()
              : Column(
                  children: [
                    for (final frequency in frequencies)
                      _FrequencyBar(
                        label: frequency,
                        value: counts[frequency]!,
                        maximum: responses.length,
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 18),
        _SectionTitle(
          title: 'Academic impact indicators',
          subtitle: 'Average self-reported scores',
        ),
        const SizedBox(height: 9),
        Row(
          children: [
            Expanded(
              child: _ScoreCard(
                icon: Icons.calendar_month_outlined,
                title: 'Study planning',
                score: planning,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: _ScoreCard(
                icon: Icons.lightbulb_outline,
                title: 'Understanding',
                score: understanding,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        _Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.insights_outlined, color: Color(0xFF75E8F2)),
                  const SizedBox(width: 8),
                  Text(
                    'Draft insight · review before reporting',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 7),
              Text(
                responses.isEmpty
                    ? 'Results will be summarised after responses are received.'
                    : '${(weeklyOrMore / responses.length * 100).round()}% of respondents report using AI tools weekly or more. Review this descriptive pattern with your supervisor before reporting it as a conclusion.',
              ),
              const SizedBox(height: 7),
              Text(
                'REVIEW BEFORE REPORTING',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: const Color(0xFFE986C3),
                  fontWeight: FontWeight.w900,
                  letterSpacing: .4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        _SectionTitle(
          title: 'Field voices',
          subtitle: 'Anonymous participant experiences',
        ),
        const SizedBox(height: 9),
        _Panel(
          child: experiences.isEmpty
              ? const _EmptyAnalysis(message: 'No open-ended responses yet.')
              : Column(
                  children: [
                    for (final experience in experiences)
                      _ExperienceCard(text: experience),
                  ],
                ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.detail,
  });
  final String label, value, detail;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(11),
    decoration: BoxDecoration(
      color: const Color(0xFF171431),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: Colors.white.withValues(alpha: .07)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: const Color(0xFF75E8F2),
            fontWeight: FontWeight.w900,
            fontSize: 9,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          value,
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w900),
        ),
        Text(detail, style: Theme.of(context).textTheme.labelSmall),
      ],
    ),
  );
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.icon,
    required this.label,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(maxWidth: 220),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: active ? const Color(0xFF143A50) : const Color(0xFF25213F),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: active ? 8 : 14, color: const Color(0xFF75E8F2)),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: const Color(0xFFDCF9FF),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.subtitle});
  final String title, subtitle;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 2),
      Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: const Color(0xFF171431),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: Colors.white.withValues(alpha: .07)),
    ),
    child: child,
  );
}

class _EmptyAnalysis extends StatelessWidget {
  const _EmptyAnalysis({
    this.message =
        'No responses yet. Share your study code when collection is ready.',
  });
  final String message;
  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.all(12), child: Text(message));
}

class _FrequencyBar extends StatelessWidget {
  const _FrequencyBar({
    required this.label,
    required this.value,
    required this.maximum,
  });
  final String label;
  final int value, maximum;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      children: [
        SizedBox(
          width: 62,
          child: Text(label, style: Theme.of(context).textTheme.labelSmall),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: maximum == 0 ? 0 : value / maximum,
              minHeight: 9,
              color: const Color(0xFF6D55FF),
              backgroundColor: Colors.white.withValues(alpha: .08),
            ),
          ),
        ),
        const SizedBox(width: 9),
        SizedBox(width: 15, child: Text('$value', textAlign: TextAlign.end)),
      ],
    ),
  );
}

class _ScoreCard extends StatelessWidget {
  const _ScoreCard({
    required this.icon,
    required this.title,
    required this.score,
  });
  final IconData icon;
  final String title;
  final double score;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: const Color(0xFF241D38),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: const Color(0xFF75E8F2)),
        const SizedBox(height: 9),
        Text(
          score == 0 ? '—' : '${score.toStringAsFixed(1)}/5',
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 2),
        Text(title, style: Theme.of(context).textTheme.labelSmall),
      ],
    ),
  );
}

class _ExperienceCard extends StatelessWidget {
  const _ExperienceCard({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 9),
    padding: const EdgeInsets.all(11),
    decoration: BoxDecoration(
      color: Colors.black.withValues(alpha: .15),
      borderRadius: BorderRadius.circular(13),
    ),
    child: Text(text),
  );
}
