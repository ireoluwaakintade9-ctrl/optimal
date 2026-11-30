import 'dart:async';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/material.dart';

import '../models/research_project.dart';
import '../models/research_source.dart';
import '../services/research_project_service.dart';
import '../services/research_source_service.dart';
import 'research_sources_screen.dart';

class ResearchPlanningScreen extends StatefulWidget {
  const ResearchPlanningScreen({
    super.key,
    required this.project,
    required this.service,
  });

  final ResearchProject project;
  final ResearchProjectService service;

  @override
  State<ResearchPlanningScreen> createState() => _ResearchPlanningScreenState();
}

class _ResearchPlanningScreenState extends State<ResearchPlanningScreen> {
  late final TextEditingController _draftController;
  late final GenerativeModel _model;
  bool _generating = false;
  bool _saving = false;
  bool _generatingSynthesis = false;
  String? _synthesisDraft;

  @override
  void initState() {
    super.initState();
    _draftController = TextEditingController(
      text: widget.project.planningNotes,
    );
    _model = FirebaseAI.googleAI().generativeModel(
      model: 'gemini-3.5-flash',
      systemInstruction: Content.system(
        'You are OPTIMAL Research Planner, an academic planning assistant. '
        'Help the researcher make a clear and feasible plan. Do not invent '
        'sources, citations, facts, or claims. State assumptions and questions '
        'the researcher should confirm with their supervisor.',
      ),
    );
  }

  @override
  void dispose() {
    _draftController.dispose();
    super.dispose();
  }

  Future<void> _generateDraft() async {
    if (_generating || _saving) return;
    setState(() => _generating = true);

    final project = widget.project;
    final prompt =
        '''
Help me plan this research study. Give guidance for the researcher to review,
not a finished thesis. Keep the suggestions specific to the information below.

Project name: ${project.title}
Topic: ${project.topic}
Research area: ${project.discipline.isEmpty ? 'Not provided' : project.discipline}
Current research question: ${project.researchQuestion.isEmpty ? 'Not provided' : project.researchQuestion}
Current aim: ${project.aim.isEmpty ? 'Not provided' : project.aim}
Expected outcome or measure: ${project.expectedMetric.isEmpty ? 'Not provided' : project.expectedMetric}
Curriculum context: ${project.curriculumContext.isEmpty ? 'Not provided' : project.curriculumContext}
Methodological approach: ${project.methodology.isEmpty ? 'Not decided' : project.methodology}
Current objectives: ${project.objectives.isEmpty ? 'Not provided' : project.objectives.join('; ')}

Return a concise, editable planning draft using these headings:
1. Refined research question
2. Aim
3. Three to five specific objectives
4. Suggested scope and key terms to define
5. Possible study design and why it may fit
6. Assumptions or details the researcher must confirm

Do not add references or citations. Do not present a design suggestion as a
final decision. If important context is missing, say what needs clarification.
''';

    try {
      final response = await _generateWithRetry(Content.text(prompt));
      final draft = response.text?.trim();
      if (draft == null || draft.isEmpty) {
        throw StateError(
          'OPTIMAL returned an empty planning draft. Try again.',
        );
      }
      if (!mounted) return;
      setState(() => _draftController.text = draft);
    } catch (error) {
      debugPrint('OPTIMAL research planning failed: $error');
      if (!mounted) return;
      final detail = error.toString().toLowerCase();
      final message =
          detail.contains('appcheck') || detail.contains('app check')
          ? 'Firebase App Check blocked this request. Try again; if it repeats, we will fix the AI connection.'
          : detail.contains('503') ||
                detail.contains('unavailable') ||
                detail.contains('deadline')
          ? 'The AI service is busy right now. I retried the request; try again in a little while.'
          : 'Could not generate a planning draft. Please try again.';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  Future<GenerateContentResponse> _generateWithRetry(Content prompt) async {
    for (var attempt = 1; attempt <= 3; attempt++) {
      try {
        return await _model.generateContent([prompt]);
      } catch (error) {
        final text = error.toString().toLowerCase();
        final temporary =
            text.contains('429') ||
            text.contains('500') ||
            text.contains('502') ||
            text.contains('503') ||
            text.contains('504') ||
            text.contains('unavailable') ||
            text.contains('deadline') ||
            text.contains('timed out');
        if (!temporary || attempt == 3) rethrow;
        await Future<void>.delayed(Duration(seconds: attempt == 1 ? 2 : 5));
      }
    }
    throw StateError('The planning request ended without a response.');
  }

  Future<void> _openSources() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ResearchSourcesScreen(
          project: widget.project,
          service: ResearchSourceService(),
        ),
      ),
    );
  }

  Future<void> _generateSynthesis(List<ResearchSource> sources) async {
    final findings = sources.where((source) => source.keyFinding.isNotEmpty).toList(growable: false);
    if (_generatingSynthesis) return;
    if (findings.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Add key findings to at least two sources first.')));
      return;
    }
    setState(() => _generatingSynthesis = true);
    final evidence = findings.map((source) => '- ${source.title} (${source.author}, ${source.year}): ${source.keyFinding}').join('\n');
    final prompt = '''
Compare only the source findings below for a research student. This is a draft for review, not a final literature review. Do not add facts, sources, claims, or citations that are not present. Name the source titles when explaining each point. If the evidence is too limited to establish agreement or disagreement, say so plainly.

Saved source findings:
$evidence

Use exactly these short headings:
Areas of agreement
Differences or limits
Review note
Write plain text only. Do not use Markdown characters such as #, *, or bullets.
''';
    try {
      final response = await _generateWithRetry(Content.text(prompt));
      final draft = response.text?.trim();
      if (draft == null || draft.isEmpty) throw StateError('OPTIMAL returned an empty comparison.');
      if (mounted) setState(() => _synthesisDraft = draft);
    } catch (error) {
      debugPrint('OPTIMAL evidence synthesis failed: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not generate the comparison. Please try again.')));
      }
    } finally {
      if (mounted) setState(() => _generatingSynthesis = false);
    }
  }

  Future<void> _saveDraft() async {
    if (_saving || _generating) return;
    final notes = _draftController.text.trim();
    if (notes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Generate or write a planning draft first.'),
        ),
      );
      return;
    }
    if (notes.length > 12000) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Keep the planning draft under 12,000 characters.'),
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      await widget.service.savePlanningNotes(
        id: widget.project.id,
        notes: notes,
      );
      if (mounted) Navigator.pop(context, notes);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save the planning draft: $error')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Plan your research')),
      body: StreamBuilder<List<ResearchSource>>(
        stream: ResearchSourceService().watchSources(widget.project.id),
        builder: (context, sourceSnapshot) {
          final sources = sourceSnapshot.data ?? const <ResearchSource>[];
          return ListView(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 30),
            children: [
              _PlannerProjectHeader(project: widget.project),
              const SizedBox(height: 10),
              _ResearchPathwayCard(sourceCount: sources.length),
              const SizedBox(height: 10),
              const _AcademicGuidanceCard(),
              const SizedBox(height: 12),
              _StudyBriefCard(project: widget.project),
              const SizedBox(height: 12),
              _LiteratureEvidencePanel(
                sources: sources,
                loading:
                    sourceSnapshot.connectionState == ConnectionState.waiting,
                error: sourceSnapshot.hasError,
                onManage: _openSources,
              ),
              const SizedBox(height: 12),
              _PlannedSynthesisCard(
                sources: sources,
                generating: _generatingSynthesis,
                draft: _synthesisDraft,
                onGenerate: () => _generateSynthesis(sources),
              ),
              const SizedBox(height: 14),
              _PlannerDraftCard(
                controller: _draftController,
                generating: _generating,
                saving: _saving,
                onGenerate: _generateDraft,
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _saving || _generating ? null : _saveDraft,
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(_saving ? 'Saving…' : 'Save reviewed draft'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(double.infinity, 52),
                  backgroundColor: const Color(0xFF6D55FF),
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PlannerProjectHeader extends StatelessWidget {
  const _PlannerProjectHeader({required this.project});

  final ResearchProject project;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF201A43), Color(0xFF102C43)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF514482)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.circle, size: 8, color: Color(0xFF27D4E6)),
              const SizedBox(width: 7),
              Text(
                'RESEARCH STUDIO  ·  STUDY BRIEF',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: const Color(0xFF91EAF0),
                  fontWeight: FontWeight.w800,
                  letterSpacing: .6,
                ),
              ),
              const Spacer(),
              if (project.discipline.isNotEmpty)
                _PlannerPill(label: project.discipline),
            ],
          ),
          const SizedBox(height: 13),
          Text(
            project.title,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            project.topic,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
          ),
          if (project.supervisor.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.person_outline_rounded,
                  size: 16,
                  color: Color(0xFFB8A9FF),
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    project.supervisor,
                    style: theme.textTheme.labelSmall,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ResearchPathwayCard extends StatelessWidget {
  const _ResearchPathwayCard({required this.sourceCount});

  final int sourceCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasSources = sourceCount > 0;
    const labels = ['Scope', 'Literature', 'Protocol', 'Data', 'Synthesis'];
    return _PlannerPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.route_outlined, color: Color(0xFF36DCE7)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Research pathway',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                hasSources ? 'Stage 2 of 5' : 'Stage 1 of 5',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: const Color(0xFFB7A8FF),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: hasSources ? .4 : .2,
              minHeight: 6,
              color: const Color(0xFF23D5E7),
              backgroundColor: Colors.white.withValues(alpha: .10),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (var i = 0; i < labels.length; i++)
                _PlannerPill(
                  label: i == 0
                      ? '✓ ${labels[i]}'
                      : i == 1 && hasSources
                      ? '${labels[i]} · $sourceCount'
                      : labels[i],
                  active: i == (hasSources ? 1 : 0),
                ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            hasSources
                ? '$sourceCount source${sourceCount == 1 ? '' : 's'} saved to this study.'
                : 'Study scope saved · literature review is the next stage.',
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _AcademicGuidanceCard extends StatelessWidget {
  const _AcademicGuidanceCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _PlannerPanel(
      color: const Color(0xFF241D38),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.verified_user_outlined, color: Color(0xFFE986C3)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Academic guidance notice',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const _PlannerPill(label: 'DRAFT'),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  'AI suggestions and summaries are preliminary. Verify evidence and review research decisions with your supervisor before submission.',
                  style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StudyBriefCard extends StatelessWidget {
  const _StudyBriefCard({required this.project});

  final ResearchProject project;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _PlannerPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.check_circle_outline, color: Color(0xFF38D4D9)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Study brief & scope',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const _PlannerPill(label: 'SAVED', active: true),
            ],
          ),
          const SizedBox(height: 12),
          _PlannerValue(
            label: 'Core research question',
            value: project.researchQuestion,
          ),
          const SizedBox(height: 9),
          _PlannerValue(label: 'Primary aim', value: project.aim),
          const SizedBox(height: 9),
          _PlannerValue(
            label: 'Expected outcome or measure',
            value: project.expectedMetric,
            accent: true,
          ),
          if (project.methodology.isNotEmpty) ...[
            const SizedBox(height: 9),
            _PlannerValue(
              label: 'Methodological approach',
              value: project.methodology,
            ),
          ],
          if (project.curriculumContext.isNotEmpty) ...[
            const SizedBox(height: 9),
            _PlannerValue(
              label: 'Curriculum context',
              value: project.curriculumContext,
            ),
          ],
        ],
      ),
    );
  }
}

class _LiteratureEvidencePanel extends StatelessWidget {
  const _LiteratureEvidencePanel({
    required this.sources,
    required this.loading,
    required this.error,
    required this.onManage,
  });

  final List<ResearchSource> sources;
  final bool loading;
  final bool error;
  final VoidCallback onManage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _PlannerPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.menu_book_outlined, color: Color(0xFF4BDCE5)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Literature evidence matrix',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                '${sources.length} saved',
                style: theme.textTheme.labelSmall,
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (loading)
            const LinearProgressIndicator(minHeight: 2)
          else if (error)
            Text(
              'Could not load saved sources right now.',
              style: theme.textTheme.bodySmall,
            )
          else if (sources.isEmpty)
            Text(
              'No sources saved yet. Add real articles or books to build your evidence list.',
              style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
            )
          else ...[
            for (final source in sources.take(3))
              Padding(
                padding: const EdgeInsets.only(top: 7),
                child: _PlannerSourceRow(source: source),
              ),
            if (sources.length > 3)
              Padding(
                padding: const EdgeInsets.only(top: 7),
                child: Text(
                  '+ ${sources.length - 3} more saved sources',
                  style: theme.textTheme.labelSmall,
                ),
              ),
          ],
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: onManage,
            icon: const Icon(Icons.library_books_outlined),
            label: Text(
              sources.isEmpty ? 'Add literature sources' : 'Manage sources',
            ),
          ),
        ],
      ),
    );
  }
}

class _PlannedSynthesisCard extends StatelessWidget {
  const _PlannedSynthesisCard({
    required this.sources,
    required this.generating,
    required this.draft,
    required this.onGenerate,
  });

  final List<ResearchSource> sources;
  final bool generating;
  final String? draft;
  final VoidCallback onGenerate;

  String _displayDraft(String value) => value
      .replaceAll('### ', '')
      .replaceAll('## ', '')
      .replaceAll('**', '')
      .replaceAll('* ', '');

  @override
  Widget build(BuildContext context) => _PlannerPanel(
    color: Color(0xFF201A38),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.auto_awesome_outlined, color: Color(0xFFB5A3FF)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(child: Text('Synthesis evidence highlights')),
                  _PlannerPill(label: sources.any((source) => source.keyFinding.isNotEmpty) ? 'IN PROGRESS' : 'NEEDS FINDINGS'),
                ],
              ),
              const SizedBox(height: 5),
              if (sources.where((source) => source.keyFinding.isNotEmpty).isEmpty)
                const Text('Add a key finding to each source before comparing evidence. OPTIMAL will not infer findings from titles alone.')
              else ...[
                const Text('Recorded findings to compare:'),
                const SizedBox(height: 8),
                for (final source in sources.where((source) => source.keyFinding.isNotEmpty).take(3))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text('• ${source.title}: ${source.keyFinding}'),
                  ),
                if (sources.where((source) => source.keyFinding.isNotEmpty).length == 1)
                  const Text('Add findings from at least one more source to identify agreement or differences.'),
                if (sources.where((source) => source.keyFinding.isNotEmpty).length >= 2) ...[
                  const SizedBox(height: 6),
                  OutlinedButton.icon(
                    onPressed: generating ? null : onGenerate,
                    icon: generating
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.auto_awesome_outlined),
                    label: Text(generating ? 'Comparing findings…' : 'Generate comparison draft'),
                  ),
                ],
                if (draft != null) ...[
                  const SizedBox(height: 10),
                  const Text('AI comparison draft'),
                  const SizedBox(height: 4),
                  Text(_displayDraft(draft!)),
                ],
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

class _PlannerDraftCard extends StatelessWidget {
  const _PlannerDraftCard({
    required this.controller,
    required this.generating,
    required this.saving,
    required this.onGenerate,
  });

  final TextEditingController controller;
  final bool generating;
  final bool saving;
  final VoidCallback onGenerate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _PlannerPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Research-plan draft',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const _PlannerPill(label: 'EDITABLE'),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            'Review the wording and discuss research decisions with your supervisor.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: generating || saving ? null : onGenerate,
              icon: generating
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.auto_awesome_outlined),
              label: Text(
                generating
                    ? 'Preparing suggestions…'
                    : 'Suggest a research plan',
              ),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF6D55FF),
                foregroundColor: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 11),
          TextField(
            controller: controller,
            minLines: 10,
            maxLines: 22,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText: 'Generate a draft or write your own planning notes.',
              alignLabelWithHint: true,
              filled: true,
              fillColor: theme.scaffoldBackgroundColor.withValues(alpha: .5),
              contentPadding: const EdgeInsets.all(14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: BorderSide(color: theme.dividerColor),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: BorderSide(color: theme.dividerColor),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlannerPanel extends StatelessWidget {
  const _PlannerPanel({required this.child, this.color});

  final Widget child;
  final Color? color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: color ?? const Color(0xFF19162C),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: Colors.white.withValues(alpha: .09)),
    ),
    child: child,
  );
}

class _PlannerValue extends StatelessWidget {
  const _PlannerValue({
    required this.label,
    required this.value,
    this.accent = false,
  });

  final String label;
  final String value;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: .15),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: theme.textTheme.labelSmall?.copyWith(
              color: accent ? const Color(0xFF66E1E9) : const Color(0xFFC1B5FF),
              fontWeight: FontWeight.w800,
              letterSpacing: .4,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value.isEmpty ? 'Not added yet' : value,
            style: theme.textTheme.bodySmall?.copyWith(
              color: value.isEmpty ? theme.colorScheme.onSurfaceVariant : null,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _PlannerSourceRow extends StatelessWidget {
  const _PlannerSourceRow({required this.source});

  final ResearchSource source;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final metadata = [
      source.author,
      source.year,
      source.type,
    ].where((value) => value.isNotEmpty).join(' · ');
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: .14),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.menu_book_outlined,
            size: 17,
            color: Color(0xFF69DDE7),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(source.title, style: theme.textTheme.labelLarge),
                if (metadata.isNotEmpty)
                  Text(metadata, style: theme.textTheme.labelSmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PlannerPill extends StatelessWidget {
  const _PlannerPill({required this.label, this.active = false});

  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(maxWidth: 140),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    decoration: BoxDecoration(
      color: active
          ? const Color(0xFF403174)
          : Colors.white.withValues(alpha: .07),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(
        color: active
            ? const Color(0xFF7762DD)
            : Colors.white.withValues(alpha: .06),
      ),
    ),
    child: Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.labelSmall
          ?.copyWith(color: active ? const Color(0xFFD6CCFF) : null),
    ),
  );
}
