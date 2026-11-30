import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../models/research_project.dart';
import '../services/research_collection_service.dart';

class ResearchCollectionScreen extends StatefulWidget {
  const ResearchCollectionScreen({super.key, required this.project});
  final ResearchProject project;
  @override
  State<ResearchCollectionScreen> createState() =>
      _ResearchCollectionScreenState();
}

class _ResearchCollectionScreenState extends State<ResearchCollectionScreen> {
  final _service = ResearchCollectionService();
  bool _working = false;
  bool _isOpen = false;
  String _code = '';

  @override
  void initState() {
    super.initState();
    _code = widget.project.publicStudyCode;
    if (_code.isNotEmpty) {
      _loadStatus();
    }
  }

  Future<void> _loadStatus() async {
    try {
      final study = await _service.getStudy(_code);
      if (mounted && study != null) {
        setState(() => _isOpen = study['isOpen'] == true);
      }
    } catch (_) {
      // The researcher can still explicitly open the collection below.
    }
  }

  Future<void> _open() async {
    setState(() => _working = true);
    try {
      final code = await _service.openStudy(widget.project);
      if (mounted)
        setState(() {
          _code = code;
          _isOpen = true;
        });
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open collection: $error')),
        );
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _setOpen(bool open) async {
    setState(() => _working = true);
    try {
      await _service.setStudyOpen(_code, open);
      if (mounted) setState(() => _isOpen = open);
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update collection: $error')),
        );
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ready = _code.isNotEmpty;
    return Scaffold(
      appBar: AppBar(title: const Text('Collect responses')),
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
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'RESEARCH STUDIO · COLLECTION',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: const Color(0xFF91EAF0),
                    fontWeight: FontWeight.w800,
                    letterSpacing: .55,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  widget.project.title,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Share the study code only after your supervisor-approved consent process is ready.',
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
                    'Responses are anonymous: OPTIMAL does not save the participant’s name, email, or account ID with their answer.',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (!ready)
            FilledButton.icon(
              onPressed: _working ? null : _open,
              icon: _working
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.lock_open_outlined),
              label: const Text('Open collection'),
            )
          else ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF1C1932),
                borderRadius: BorderRadius.circular(17),
                border: Border.all(
                  color: const Color(0xFF66DDE9).withValues(alpha: .24),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _isOpen ? 'COLLECTION OPEN' : 'STUDY CODE READY',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: const Color(0xFF66DDE9),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 7),
                  SelectableText(
                    _code,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 7),
                  const Text(
                    'Students sign in to OPTIMAL, open Research Workspace, select Participate in a study, and enter this code.',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: _working ? null : () => _setOpen(!_isOpen),
              icon: Icon(
                _isOpen
                    ? Icons.pause_circle_outline
                    : Icons.play_circle_outline,
              ),
              label: Text(_isOpen ? 'Close collection' : 'Open collection'),
            ),
            const SizedBox(height: 16),
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _service.watchResponses(_code),
              builder: (context, snapshot) {
                final responses = snapshot.data?.docs ?? const [];
                return Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1C1932),
                    borderRadius: BorderRadius.circular(17),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Anonymous responses · ${responses.length}',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (responses.isEmpty)
                        const Text('No responses yet.')
                      else
                        ...responses
                            .take(5)
                            .map(
                              (response) => Padding(
                                padding: const EdgeInsets.only(bottom: 9),
                                child: Text(
                                  '${response.data()['level']} · ${response.data()['frequency']}\n${response.data()['experience']}',
                                ),
                              ),
                            ),
                    ],
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}
