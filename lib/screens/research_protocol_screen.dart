import 'dart:async';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/material.dart';

import '../models/research_project.dart';
import '../models/research_source.dart';
import '../services/research_project_service.dart';
import '../services/research_source_service.dart';

class ResearchProtocolScreen extends StatefulWidget {
  const ResearchProtocolScreen({
    super.key,
    required this.project,
    required this.service,
  });

  final ResearchProject project;
  final ResearchProjectService service;

  @override
  State<ResearchProtocolScreen> createState() => _ResearchProtocolScreenState();
}

class _ResearchProtocolScreenState extends State<ResearchProtocolScreen> {
  late final TextEditingController _draftController;
  late final GenerativeModel _model;
  bool _generating = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _draftController = TextEditingController(
      text: widget.project.protocolNotes,
    );
    _model = FirebaseAI.googleAI().generativeModel(
      model: 'gemini-3.5-flash',
      systemInstruction: Content.system(
        'You are OPTIMAL Research Protocol Assistant. Create a cautious, editable research-protocol draft. Do not invent facts, sources, citations, approvals, or results. Clearly identify details that require supervisor or ethics-review confirmation.',
      ),
    );
  }

  @override
  void dispose() {
    _draftController.dispose();
    super.dispose();
  }

  Future<void> _generate(List<ResearchSource> sources) async {
    if (_generating || _saving) return;
    if (sources.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Add at least one source before generating a protocol draft.',
          ),
        ),
      );
      return;
    }
    setState(() => _generating = true);
    final project = widget.project;
    final evidence = sources
        .map(
          (source) =>
              '- ${source.title} (${source.author.isEmpty ? 'Author not recorded' : source.author}, ${source.year.isEmpty ? 'year not recorded' : source.year}): ${source.keyFinding.isEmpty ? 'No key finding recorded.' : source.keyFinding}',
        )
        .join('\n');
    final prompt =
        '''
Draft a concise research protocol for the researcher to edit and confirm.

Project: ${project.title}
Topic: ${project.topic}
Discipline: ${project.discipline.isEmpty ? 'Not provided' : project.discipline}
Research question: ${project.researchQuestion.isEmpty ? 'Not provided' : project.researchQuestion}
Aim: ${project.aim.isEmpty ? 'Not provided' : project.aim}
Objectives: ${project.objectives.isEmpty ? 'Not provided' : project.objectives.join('; ')}
Methodology: ${project.methodology.isEmpty ? 'Not decided' : project.methodology}

Saved source notes (use only these records; do not create citations):
$evidence

Use these headings exactly:
1. Working title and question
2. Aim and objectives
3. Proposed design
4. Participants or data sources
5. Collection procedure
6. Analysis approach
7. Ethics and approvals to confirm
8. Evidence notes and limitations

Where details are missing, write "To confirm" rather than guessing. Plain text only; no Markdown symbols.
''';
    try {
      final response = await _model.generateContent([Content.text(prompt)]);
      final draft = response.text?.trim();
      if (draft == null || draft.isEmpty)
        throw StateError('OPTIMAL returned an empty protocol draft.');
      if (mounted) {
        setState(() => _draftController.text = draft);
      }
    } catch (error) {
      debugPrint('OPTIMAL protocol generation failed: $error');
      if (!mounted) return;
      final detail = error.toString().toLowerCase();
      final message =
          detail.contains('429') ||
              detail.contains('quota') ||
              detail.contains('limit')
          ? 'The AI service is at its current usage limit. Wait a little, then try again.'
          : 'Could not generate a protocol draft. Please try again.';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  Future<void> _save() async {
    if (_saving || _generating) return;
    final notes = _draftController.text.trim();
    if (notes.isEmpty || notes.length > 12000) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            notes.isEmpty
                ? 'Generate or write a protocol draft first.'
                : 'Keep the protocol draft under 12,000 characters.',
          ),
        ),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.service.saveProtocolNotes(
        id: widget.project.id,
        notes: notes,
      );
      if (mounted) {
        Navigator.pop(context);
      }
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save the protocol draft: $error')),
        );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Protocol Synthesis')),
    body: StreamBuilder<List<ResearchSource>>(
      stream: ResearchSourceService().watchSources(widget.project.id),
      builder: (context, snapshot) {
        final sources = snapshot.data ?? const <ResearchSource>[];
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
          children: [
            _Header(project: widget.project, sourceCount: sources.length),
            const SizedBox(height: 12),
            const _Notice(),
            const SizedBox(height: 12),
            TextField(
              controller: _draftController,
              minLines: 16,
              maxLines: null,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Editable protocol draft',
                hintText: 'Generate a draft or write your protocol here.',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _generating || _saving
                  ? null
                  : () => _generate(sources),
              icon: _generating
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.auto_awesome_outlined),
              label: Text(
                _generating ? 'Generating…' : 'Generate review draft',
              ),
            ),
            const SizedBox(height: 9),
            OutlinedButton.icon(
              onPressed: _saving || _generating ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(_saving ? 'Saving…' : 'Save protocol draft'),
            ),
          ],
        );
      },
    ),
  );
}

class _Header extends StatelessWidget {
  const _Header({required this.project, required this.sourceCount});
  final ResearchProject project;
  final int sourceCount;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFF211C4A), Color(0xFF182C48)],
      ),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'PROTOCOL · REVIEW DRAFT',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: const Color(0xFF91EAF0),
            fontWeight: FontWeight.w800,
            letterSpacing: .55,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          project.title,
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          '$sourceCount saved source${sourceCount == 1 ? '' : 's'} available for evidence notes.',
        ),
      ],
    ),
  );
}

class _Notice extends StatelessWidget {
  const _Notice();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: const Color(0xFF241D38),
      borderRadius: BorderRadius.circular(14),
    ),
    child: const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.verified_user_outlined, color: Color(0xFFE986C3)),
        SizedBox(width: 10),
        Expanded(
          child: Text(
            'This is a working draft, not an approved protocol. Confirm methodology, ethics, consent, and data handling with your supervisor or ethics board.',
          ),
        ),
      ],
    ),
  );
}
