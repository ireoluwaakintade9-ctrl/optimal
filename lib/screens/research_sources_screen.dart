import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/research_project.dart';
import '../models/research_source.dart';
import '../services/research_source_service.dart';

class ResearchSourcesScreen extends StatelessWidget {
  const ResearchSourcesScreen({
    super.key,
    required this.project,
    required this.service,
  });

  final ResearchProject project;
  final ResearchSourceService service;

  Future<void> _editSource(BuildContext context, [ResearchSource? source]) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => _ResearchSourceFormScreen(
          projectId: project.id,
          service: service,
          source: source,
        ),
      ),
    );
  }

  Future<void> _deleteSource(BuildContext context, ResearchSource source) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove this source?'),
        content: Text('“${source.title}” will be removed from this project.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep source'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (shouldDelete != true || !context.mounted) return;
    try {
      await service.deleteSource(project.id, source.id);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not remove the source: $error')),
      );
    }
  }

  Future<void> _openSource(BuildContext context, String value) async {
    final uri = Uri.tryParse(value);
    if (uri == null || !{'http', 'https'}.contains(uri.scheme)) return;
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open this source link.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Literature and sources'),
        actions: [
          IconButton(
            tooltip: 'Add source',
            onPressed: () => _editSource(context),
            icon: const Icon(Icons.add_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _editSource(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add source'),
      ),
      body: StreamBuilder<List<ResearchSource>>(
        stream: service.watchSources(project.id),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Could not load sources: ${snapshot.error}'),
              ),
            );
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final sources = snapshot.data ?? const <ResearchSource>[];
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      accent.withValues(alpha: .28),
                      const Color(0xFF082B40),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: accent.withValues(alpha: .45)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Icon(Icons.menu_book_rounded, color: accent, size: 20),
                      const SizedBox(width: 9),
                      Text('RESEARCH STUDIO  ·  LITERATURE',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: accent,
                            fontWeight: FontWeight.w800,
                            letterSpacing: .5,
                          )),
                    ]),
                    const SizedBox(height: 14),
                    Text('Build your source library',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        )),
                    const SizedBox(height: 6),
                    Text('Keep useful research materials together for ${project.title}.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        )),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(children: [
                    Icon(Icons.library_books_outlined, color: accent),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Literature evidence',
                              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 3),
                          Text('${sources.length} ${sources.length == 1 ? 'source' : 'sources'} saved',
                              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                        ],
                      ),
                    ),
                    Icon(Icons.auto_awesome_outlined, color: accent),
                  ]),
                ),
              ),
              if (sources.isEmpty) ...[
                const SizedBox(height: 14),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
                    child: Column(children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: .13),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Icon(Icons.menu_book_rounded, size: 32, color: accent),
                      ),
                      const SizedBox(height: 16),
                      Text('Start with a useful source',
                          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 8),
                      Text('Add an article, book, report, or trusted web page. You can save its citation and notes here.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: () => _editSource(context),
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Add your first source'),
                      ),
                    ]),
                  ),
                ),
              ] else ...[
                const SizedBox(height: 14),
                Text('SAVED SOURCES', style: theme.textTheme.labelMedium?.copyWith(
                  color: accent, fontWeight: FontWeight.w800, letterSpacing: .6,
                )),
                const SizedBox(height: 8),
                ...sources.map((source) {
              final metadata = [
                source.author,
                source.year,
                source.type,
              ].where((part) => part.isNotEmpty).join(' · ');
              return Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    child: Icon(Icons.menu_book_outlined),
                  ),
                  title: Text(source.title),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (metadata.isNotEmpty) Text(metadata),
                      if (source.notes.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 5),
                          child: Text(
                            source.notes,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      if (source.keyFinding.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 5),
                          child: Text(
                            'Key finding: ${source.keyFinding}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                  ),
                  isThreeLine: source.notes.isNotEmpty || source.keyFinding.isNotEmpty,
                  trailing: PopupMenuButton<String>(
                    tooltip: 'Source actions',
                    onSelected: (action) async {
                      switch (action) {
                        case 'open':
                          await _openSource(context, source.url);
                          break;
                        case 'edit':
                          await _editSource(context, source);
                          break;
                        case 'delete':
                          await _deleteSource(context, source);
                          break;
                      }
                    },
                    itemBuilder: (_) => [
                      if (source.url.isNotEmpty)
                        const PopupMenuItem(
                          value: 'open',
                          child: Text('Open link'),
                        ),
                      const PopupMenuItem(
                        value: 'edit',
                        child: Text('Edit'),
                      ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Text('Remove'),
                      ),
                    ],
                  ),
                  onTap: source.url.isEmpty
                      ? null
                      : () => _openSource(context, source.url),
                ),
              );
                }),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _ResearchSourceFormScreen extends StatefulWidget {
  const _ResearchSourceFormScreen({
    required this.projectId,
    required this.service,
    this.source,
  });

  final String projectId;
  final ResearchSourceService service;
  final ResearchSource? source;

  @override
  State<_ResearchSourceFormScreen> createState() =>
      _ResearchSourceFormScreenState();
}

class _ResearchSourceFormScreenState extends State<_ResearchSourceFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _author;
  late final TextEditingController _year;
  late final TextEditingController _url;
  late final TextEditingController _notes;
  late final TextEditingController _keyFinding;
  static const _types = [
    'Journal article',
    'Book',
    'Report',
    'Web page',
    'Other',
  ];
  late String _type;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final source = widget.source;
    _title = TextEditingController(text: source?.title ?? '');
    _author = TextEditingController(text: source?.author ?? '');
    _year = TextEditingController(text: source?.year ?? '');
    _url = TextEditingController(text: source?.url ?? '');
    _notes = TextEditingController(text: source?.notes ?? '');
    _keyFinding = TextEditingController(text: source?.keyFinding ?? '');
    _type = source?.type ?? _types.first;
  }

  @override
  void dispose() {
    _title.dispose();
    _author.dispose();
    _year.dispose();
    _url.dispose();
    _notes.dispose();
    _keyFinding.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await widget.service.saveSource(
        projectId: widget.projectId,
        sourceId: widget.source?.id,
        title: _title.text,
        author: _author.text,
        year: _year.text,
        type: _type,
        url: _url.text,
        notes: _notes.text,
        keyFinding: _keyFinding.text,
      );
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save source: $error')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.source == null ? 'Add source' : 'Edit source'),
      actions: [
        TextButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Saving…' : 'Save'),
        ),
        const SizedBox(width: 8),
      ],
    ),
    body: Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 30),
        children: [
          TextFormField(
            controller: _title,
            autofocus: true,
            maxLength: 240,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Source title',
              hintText: 'Article, book, report, or page title',
            ),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Add a title for this source.'
                : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _author,
            maxLength: 180,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Author or organization'),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _year,
                  maxLength: 12,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Year'),
                  validator: (value) {
                    final year = value?.trim() ?? '';
                    if (year.isEmpty) return null;
                    if (!RegExp(r'^\d{4}$').hasMatch(year)) {
                      return 'Use a 4-digit year';
                    }
                    final number = int.parse(year);
                    if (number < 1000 || number > DateTime.now().year + 1) {
                      return 'Check the year';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _type,
                  decoration: const InputDecoration(labelText: 'Type'),
                  items: _types
                      .map((type) => DropdownMenuItem(value: type, child: Text(type)))
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _type = value);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _url,
            maxLength: 2000,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(
              labelText: 'Link (optional)',
              hintText: 'https://…',
            ),
            validator: (value) {
              final text = value?.trim() ?? '';
              if (text.isEmpty) return null;
              final uri = Uri.tryParse(text);
              if (uri == null || !{'http', 'https'}.contains(uri.scheme)) {
                return 'Enter a link beginning with https://';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _notes,
            minLines: 3,
            maxLines: 7,
            maxLength: 3000,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Notes for your review',
              hintText: 'What might be useful for your study?',
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _keyFinding,
            minLines: 2,
            maxLines: 5,
            maxLength: 2000,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Key finding (optional)',
              hintText: 'What did this source find that matters for your study?',
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.save_outlined),
            label: Text(_saving ? 'Saving…' : 'Save source'),
          ),
        ],
      ),
    ),
  );
}
