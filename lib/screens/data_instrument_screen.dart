import 'package:flutter/material.dart';

import '../models/research_project.dart';
import '../services/research_project_service.dart';

class DataInstrumentScreen extends StatefulWidget {
  const DataInstrumentScreen({
    super.key,
    required this.project,
    required this.service,
  });

  final ResearchProject project;
  final ResearchProjectService service;

  @override
  State<DataInstrumentScreen> createState() => _DataInstrumentScreenState();
}

class _DataInstrumentScreenState extends State<DataInstrumentScreen> {
  late final TextEditingController _controller;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.project.dataInstrumentNotes.isEmpty
          ? _defaultInstrument(widget.project)
          : widget.project.dataInstrumentNotes,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _defaultInstrument(ResearchProject project) =>
      '''DRAFT QUESTIONNAIRE

Project: ${project.title}
Purpose: ${project.aim.isEmpty ? 'To confirm with supervisor.' : project.aim}

Participant information and consent
State the purpose, voluntary participation, privacy, and the right to stop. Obtain required ethics approval before collecting responses.

Section A · Background
1. What is your current level of study?
2. What programme are you enrolled in?

Section B · Use of AI learning assistants
3. How often do you use AI learning assistants for studying?
4. Which study activities do you use them for? Select all that apply.
5. What guidance have you received on using AI tools for learning?

Section C · Study habits and understanding
6. AI learning assistants help me plan my independent study. Strongly disagree / Disagree / Neutral / Agree / Strongly agree
7. AI learning assistants help me understand difficult course concepts. Strongly disagree / Disagree / Neutral / Agree / Strongly agree
8. Describe one benefit and one challenge you experience when using AI learning assistants.

Supervisor and ethics checks
• Confirm each question maps to the research objectives.
• Check wording, participant eligibility, consent, data protection, and approval requirements.
• Pilot the instrument before formal data collection.
''';

  Future<void> _save() async {
    final notes = _controller.text.trim();
    if (notes.isEmpty || notes.length > 12000) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            notes.isEmpty
                ? 'Write a data instrument first.'
                : 'Keep the instrument under 12,000 characters.',
          ),
        ),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.service.saveDataInstrument(
        id: widget.project.id,
        notes: notes,
      );
      if (mounted) {
        Navigator.pop(context);
      }
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save the data instrument: $error')),
        );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Data Instrument')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 30),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF211C4A), Color(0xFF182C48)],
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
                    const Icon(Icons.poll_outlined, color: Color(0xFF66DDE9)),
                    const SizedBox(width: 8),
                    Text(
                      'RESEARCH STUDIO · DATA',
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
                  'Create and refine a questionnaire or interview guide for review.',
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
                    'This is a draft instrument. Confirm its questions, consent process, privacy measures, and ethics approval with your supervisor before collecting data.',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _controller,
            minLines: 18,
            maxLines: null,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Editable data instrument',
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
            label: Text(_saving ? 'Saving…' : 'Save data instrument'),
          ),
        ],
      ),
    );
  }
}
