import 'package:flutter/material.dart';

import '../services/research_collection_service.dart';

class ParticipateStudyScreen extends StatefulWidget {
  const ParticipateStudyScreen({super.key});
  @override
  State<ParticipateStudyScreen> createState() => _ParticipateStudyScreenState();
}

class _ParticipateStudyScreenState extends State<ParticipateStudyScreen> {
  final _service = ResearchCollectionService();
  final _code = TextEditingController();
  bool _loading = false;
  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    final code = _code.text.trim().toUpperCase();
    if (code.isEmpty) return;
    setState(() => _loading = true);
    try {
      final study = await _service.getOpenStudy(code);
      if (!mounted) return;
      if (study == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'This study code is unavailable or collection is closed.',
            ),
          ),
        );
      } else {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => _ParticipantForm(code: code, study: study),
          ),
        );
      }
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open this study. Try again.'),
          ),
        );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Participate in a study')),
    body: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Enter the study code shared by your researcher. Your questionnaire answers are submitted anonymously.',
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _code,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(
              labelText: 'Study code',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _loading ? null : _continue,
            icon: const Icon(Icons.arrow_forward),
            label: Text(_loading ? 'Opening…' : 'Continue'),
          ),
        ],
      ),
    ),
  );
}

class _ParticipantForm extends StatefulWidget {
  const _ParticipantForm({required this.code, required this.study});
  final String code;
  final Map<String, dynamic> study;
  @override
  State<_ParticipantForm> createState() => _ParticipantFormState();
}

class _ParticipantFormState extends State<_ParticipantForm> {
  final _service = ResearchCollectionService();
  final _level = TextEditingController();
  final _programme = TextEditingController();
  final _experience = TextEditingController();
  bool _consent = false, _sending = false;
  String _frequency = 'Weekly',
      _guidance = 'No',
      _planning = 'Neutral',
      _understanding = 'Neutral';
  final Set<String> _activities = {};
  @override
  void dispose() {
    _level.dispose();
    _programme.dispose();
    _experience.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_consent ||
        _level.text.trim().isEmpty ||
        _programme.text.trim().isEmpty ||
        _activities.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Complete the required fields and give consent first.'),
        ),
      );
      return;
    }
    setState(() => _sending = true);
    try {
      await _service.submitResponse(
        code: widget.code,
        level: _level.text,
        programme: _programme.text,
        frequency: _frequency,
        activities: _activities.toList(),
        guidance: _guidance,
        planningSupport: _planning,
        understandingSupport: _understanding,
        experience: _experience.text,
      );
      if (mounted) Navigator.popUntil(context, (route) => route.isFirst);
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not submit your response. Please try again.'),
          ),
        );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Study questionnaire')),
      body: ListView(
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
              border: Border.all(
                color: const Color(0xFF715CFF).withValues(alpha: .32),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'RESEARCH STUDY · PARTICIPANT FORM',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: const Color(0xFF75E8F2),
                    fontWeight: FontWeight.w800,
                    letterSpacing: .55,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  widget.study['title'] as String,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    fontSize: 23,
                    letterSpacing: -.45,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Your answers will be submitted anonymously. Please answer based on your own learning experience.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFF241D38),
              borderRadius: BorderRadius.circular(16),
            ),
            child: CheckboxListTile(
              value: _consent,
              onChanged: (value) => setState(() => _consent = value ?? false),
              activeColor: const Color(0xFF6D55FF),
              title: Text(
                'I have read the study information and voluntarily consent to take part.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: const Padding(
                padding: EdgeInsets.only(top: 3),
                child: Text(
                  'You may stop at any time before submitting this form.',
                ),
              ),
              controlAffinity: ListTileControlAffinity.leading,
            ),
          ),
          const SizedBox(height: 16),
          _sectionLabel(theme, '01', 'ABOUT YOU'),
          const SizedBox(height: 9),
          _formCard([
            TextField(
              controller: _level,
              decoration: const InputDecoration(
                labelText: 'Current level of study *',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _programme,
              decoration: const InputDecoration(labelText: 'Programme *'),
            ),
          ]),
          const SizedBox(height: 16),
          _sectionLabel(theme, '02', 'YOUR USE OF AI TOOLS'),
          const SizedBox(height: 9),
          _formCard([
            _choice(
              'How often do you use AI learning assistants for studying?',
              _frequency,
              ['Daily', 'Weekly', 'Monthly', 'Rarely', 'Never'],
              (v) => setState(() => _frequency = v!),
            ),
            const SizedBox(height: 5),
            Text(
              'Which study activities do you use them for? *',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            ...[
              'Explaining concepts',
              'Summarising notes',
              'Practice questions',
              'Writing support',
              'Planning study time',
              'Other',
            ].map(
              (item) => CheckboxListTile(
                value: _activities.contains(item),
                onChanged: (value) => setState(
                  () => value == true
                      ? _activities.add(item)
                      : _activities.remove(item),
                ),
                title: Text(item),
                dense: true,
                controlAffinity: ListTileControlAffinity.leading,
              ),
            ),
          ]),
          const SizedBox(height: 16),
          _sectionLabel(theme, '03', 'LEARNING EXPERIENCE'),
          const SizedBox(height: 9),
          _formCard([
            _choice(
              'Have you received guidance on responsible AI use?',
              _guidance,
              ['Yes', 'No', 'Not sure'],
              (v) => setState(() => _guidance = v!),
            ),
            _choice(
              'AI assistants help me plan independent study.',
              _planning,
              [
                'Strongly disagree',
                'Disagree',
                'Neutral',
                'Agree',
                'Strongly agree',
              ],
              (v) => setState(() => _planning = v!),
            ),
            _choice(
              'AI assistants help me understand difficult concepts.',
              _understanding,
              [
                'Strongly disagree',
                'Disagree',
                'Neutral',
                'Agree',
                'Strongly agree',
              ],
              (v) => setState(() => _understanding = v!),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _experience,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Describe one benefit and one challenge (optional)',
              ),
            ),
          ]),
          const SizedBox(height: 16),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size(double.infinity, 54),
              backgroundColor: const Color(0xFF6D55FF),
              foregroundColor: Colors.white,
            ),
            onPressed: _sending ? null : _submit,
            icon: _sending
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.lock_outline),
            label: Text(_sending ? 'Submitting…' : 'Submit response'),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              'Your identity is not attached to this response.',
              style: theme.textTheme.labelSmall,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(ThemeData theme, String number, String title) => Row(
    children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFF66DDE9).withValues(alpha: .14),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          number,
          style: theme.textTheme.labelSmall?.copyWith(
            color: const Color(0xFF75E8F2),
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
      const SizedBox(width: 8),
      Text(
        title,
        style: theme.textTheme.labelSmall?.copyWith(
          color: const Color(0xFF75E8F2),
          fontWeight: FontWeight.w900,
          letterSpacing: .5,
        ),
      ),
    ],
  );

  Widget _formCard(List<Widget> children) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFF171431),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: Colors.white.withValues(alpha: .07)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    ),
  );
  Widget _choice(
    String title,
    String value,
    List<String> options,
    ValueChanged<String?> onChanged,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: DropdownButtonFormField<String>(
      value: value,
      decoration: InputDecoration(
        labelText: title,
        border: const OutlineInputBorder(),
      ),
      items: options
          .map((item) => DropdownMenuItem(value: item, child: Text(item)))
          .toList(),
      onChanged: onChanged,
    ),
  );
}
