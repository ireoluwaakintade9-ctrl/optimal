import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/research_project.dart';
import '../services/research_collection_service.dart';

class ResearchExportScreen extends StatelessWidget {
  const ResearchExportScreen({super.key, required this.project});

  final ResearchProject project;

  String _csvCell(Object? value) {
    final text = value is List ? value.join('; ') : '${value ?? ''}';
    return '"${text.replaceAll('"', '""')}"';
  }

  String _csv(List<Map<String, dynamic>> responses) {
    const fields = [
      'level',
      'programme',
      'frequency',
      'activities',
      'guidance',
      'planningSupport',
      'understandingSupport',
      'experience',
    ];
    final rows = <String>[
      fields.join(','),
      ...responses.map(
        (response) =>
            fields.map((field) => _csvCell(response[field])).join(','),
      ),
    ];
    return rows.join('\n');
  }

  int _score(String value) => switch (value) {
    'Strongly disagree' => 1,
    'Disagree' => 2,
    'Neutral' => 3,
    'Agree' => 4,
    'Strongly agree' => 5,
    _ => 0,
  };

  double _average(List<Map<String, dynamic>> responses, String field) {
    final scores = responses
        .map((r) => _score(r[field] as String? ?? ''))
        .where((s) => s > 0)
        .toList();
    return scores.isEmpty ? 0 : scores.reduce((a, b) => a + b) / scores.length;
  }

  String _summary(List<Map<String, dynamic>> responses) {
    final total = responses.length;
    final weekly = responses
        .where((r) => {'Daily', 'Weekly'}.contains(r['frequency']))
        .length;
    final planning = _average(responses, 'planningSupport');
    final understanding = _average(responses, 'understandingSupport');
    return '''OPTIMAL RESEARCH RESULTS SUMMARY

Project: ${project.title}
Topic: ${project.topic}
Study code: ${project.publicStudyCode}
Anonymous responses received: $total

Descriptive patterns
${total == 0 ? 'No responses have been received yet.' : '${(weekly / total * 100).round()}% of respondents report using AI learning assistants weekly or more.'}
Average independent-study planning support: ${planning == 0 ? 'Not available' : '${planning.toStringAsFixed(1)}/5'}
Average understanding support: ${understanding == 0 ? 'Not available' : '${understanding.toStringAsFixed(1)}/5'}

Research note
This is a descriptive working summary of anonymous responses. Review the findings, limitations, methodology, and any conclusions with your supervisor before reporting or publishing.
''';
  }

  Future<void> _copy(BuildContext context, String text, String label) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '$label copied. You can paste it into Excel, Word, or Google Docs.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (project.publicStudyCode.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Export results')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(28),
            child: Text(
              'Open collection before exporting results.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Export results')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: ResearchCollectionService().watchResponses(
          project.publicStudyCode,
        ),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final responses = snapshot.data!.docs
              .map((document) => document.data())
              .toList(growable: false);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 30),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF211C4A), Color(0xFF163D5B)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'RESEARCH STUDIO · EXPORT',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: const Color(0xFF75E8F2),
                        fontWeight: FontWeight.w900,
                        letterSpacing: .55,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      project.title,
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800, fontSize: 23),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${responses.length} anonymous response${responses.length == 1 ? '' : 's'} ready for export',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: const Color(0xFF241D38),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.privacy_tip_outlined, color: Color(0xFFE986C3)),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Exports contain questionnaire answers only. OPTIMAL does not export participant names, emails, or account IDs.',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              _ExportOption(
                icon: Icons.table_chart_outlined,
                title: 'CSV data',
                detail: 'Copy anonymous questionnaire responses for Excel or Google Sheets.',
                action: 'Copy CSV data',
                onPressed: () => _copy(context, _csv(responses), 'CSV data'),
              ),
              const SizedBox(height: 11),
              _ExportOption(
                icon: Icons.description_outlined,
                title: 'Supervisor summary',
                detail: 'Copy a concise descriptive summary for review in Word or Google Docs.',
                action: 'Copy summary',
                onPressed: () =>
                    _copy(context, _summary(responses), 'Supervisor summary'),
              ),
              const SizedBox(height: 18),
              Text(
                'Before sharing',
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              const Text(
                'Check the data, remove any details that could indirectly identify a participant, and review your interpretation with your supervisor.',
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ExportOption extends StatelessWidget {
  const _ExportOption({
    required this.icon,
    required this.title,
    required this.detail,
    required this.action,
    required this.onPressed,
  });
  final IconData icon;
  final String title, detail, action;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: const Color(0xFF171431),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: Colors.white.withValues(alpha: .07)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: const Color(0xFF75E8F2)),
        const SizedBox(height: 10),
        Text(
          title,
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text(detail, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: onPressed,
          icon: const Icon(Icons.copy_outlined),
          label: Text(action),
        ),
      ],
    ),
  );
}
