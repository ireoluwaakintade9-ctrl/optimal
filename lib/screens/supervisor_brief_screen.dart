import 'package:flutter/material.dart';

import '../models/research_project.dart';
import '../services/research_project_service.dart';

class SupervisorBriefScreen extends StatefulWidget {
  const SupervisorBriefScreen({
    super.key,
    required this.project,
    required this.service,
  });
  final ResearchProject project;
  final ResearchProjectService service;
  @override
  State<SupervisorBriefScreen> createState() => _SupervisorBriefScreenState();
}

class _SupervisorBriefScreenState extends State<SupervisorBriefScreen> {
  late final TextEditingController _controller;
  bool _saving = false;
  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.project.supervisorBriefNotes.isEmpty
          ? _defaultBrief(widget.project)
          : widget.project.supervisorBriefNotes,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _defaultBrief(ResearchProject project) =>
      '''SUPERVISOR REVIEW BRIEF

Project: ${project.title}
Topic: ${project.topic}
Research question: ${project.researchQuestion.isEmpty ? 'To confirm' : project.researchQuestion}
Aim: ${project.aim.isEmpty ? 'To confirm' : project.aim}
Objectives: ${project.objectives.isEmpty ? 'To confirm' : project.objectives.join('; ')}
Methodology: ${project.methodology.isEmpty ? 'To confirm' : project.methodology}

Items for supervisor review:
• Confirm the research question and scope.
• Confirm the proposed methodology and ethical requirements.
• Identify the next evidence or data-collection step.
''';
  Future<void> _save() async {
    final notes = _controller.text.trim();
    if (notes.isEmpty || notes.length > 12000) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            notes.isEmpty
                ? 'Write a supervisor brief first.'
                : 'Keep the brief under 12,000 characters.',
          ),
        ),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.service.saveSupervisorBrief(
        id: widget.project.id,
        notes: notes,
      );
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save the brief: $error')),
        );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Supervisor Brief')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 30),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF211C4A), Color(0xFF182C48)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: const Color(0xFF715CFF).withValues(alpha: .35),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.supervisor_account_outlined,
                      color: Color(0xFF66DDE9),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'RESEARCH STUDIO · REVIEW',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: const Color(0xFF91EAF0),
                        fontWeight: FontWeight.w800,
                        letterSpacing: .55,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 13),
                Text(
                  widget.project.title,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Prepare a concise, editable review brief for your supervisor.',
                  style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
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
                Icon(Icons.verified_user_outlined, color: Color(0xFFE986C3)),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Review all claims, methods, ethics, and next steps with your supervisor before sharing or submitting research work.',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _controller,
            minLines: 16,
            maxLines: null,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Editable supervisor brief',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size(double.infinity, 52),
              backgroundColor: const Color(0xFF6D55FF),
              foregroundColor: Colors.white,
            ),
            onPressed: _saving ? null : _save,
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_outlined),
            label: Text(_saving ? 'Saving…' : 'Save review brief'),
          ),
        ],
      ),
    );
  }
}
