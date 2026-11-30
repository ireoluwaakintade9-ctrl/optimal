import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'settings_screen.dart';

class AiSessionScreen extends StatefulWidget {
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode>? onThemeModeChanged;

  const AiSessionScreen({
    super.key,
    this.themeMode = ThemeMode.system,
    this.onThemeModeChanged,
  });

  @override
  State<AiSessionScreen> createState() => _AiSessionScreenState();
}

class _AiSessionScreenState extends State<AiSessionScreen> {
  final TextEditingController _messageController = TextEditingController();
  final List<Map<String, String>> _messages = [];
  final SpeechToText _speechToText = SpeechToText();
  PlatformFile? _attachment;

  late final GenerativeModel _model;
  late final GenerativeModel _groundedModel;
  late ChatSession _chat;
  bool _isSending = false;
  bool _isListening = false;
  bool _isStartingVoiceInput = false;
  String? _conversationId;
  bool _isLoadingConversation = false;

  @override
  void initState() {
    super.initState();

    _model = FirebaseAI.googleAI().generativeModel(
      model: 'gemini-3.5-flash',
      systemInstruction: Content.system(
        'You are Lyra, OPTIMAL\'s friendly and age-appropriate learning companion. '
        'Always refer to yourself as Lyra, never as OPTIMAL. '
        'Explain ideas clearly, use examples, and help learners understand '
        'rather than simply giving answers. Use plain text: do not use Markdown '
        'symbols such as #, **, or * for headings, bold text, or lists.',
      ),
    );

    _groundedModel = FirebaseAI.googleAI().generativeModel(
      model: 'gemini-3.5-flash',
      tools: [Tool.googleSearch()],
      systemInstruction: Content.system(
        'You are Lyra, OPTIMAL\'s accurate, friendly, and age-appropriate '
        'learning companion. Always refer to yourself as Lyra, never as '
        'OPTIMAL. For time-sensitive or factual questions, use Google Search '
        'before answering and base the answer on the sources found. Do not '
        'guess or present stale information as current. Explain clearly in '
        'plain text, without Markdown heading or bold symbols.',
      ),
    );

    _chat = _model.startChat();
  }

  Future<void> _sendMessage({String? retryMessage}) async {
    if (_isSending) return;

    if (retryMessage == null && _speechToText.isListening) {
      try {
        await _speechToText.stop();
      } catch (error) {
        debugPrint('OPTIMAL voice input stop failed: $error');
      }
      if (mounted) setState(() => _isListening = false);
    }

    final message = (retryMessage ?? _messageController.text).trim();
    final attachment = retryMessage == null ? _attachment : null;
    if (message.isEmpty && attachment == null) return;
    final prompt = message.isEmpty
        ? 'Please explain this attachment.'
        : message;

    setState(() {
      if (retryMessage == null) {
        _messageController.clear();
        _messages.add({
          'sender': 'user',
          'message': attachment == null
              ? prompt
              : '$prompt\n📎 ${attachment.name}',
        });
        _attachment = null;
      } else {
        _messages.removeWhere(
          (item) =>
              item['sender'] == 'error' && item['retryMessage'] == message,
        );
      }
      _isSending = true;
    });

    try {
      if (retryMessage == null) {
        await _saveMessage('user', message);
      }
      final request = _contentForMessage(prompt, attachment);
      final usesLiveSearch = _needsLiveVerification(prompt);
      final response = usesLiveSearch
          ? await _sendGroundedWithRetry(request)
          : await _sendWithRetry(request);
      if (!mounted) return;

      final answer = _plainText(
        _answerWithSources(response, usesLiveSearch).trim(),
      );

      setState(() {
        if (answer == null || answer.isEmpty) {
          _addRetryableError(
            message,
            'The tutor returned an empty reply. Tap “Try again” to resend your question.',
          );
        } else {
          _messages.add({'sender': 'ai', 'message': answer});
        }
      });
      if (answer != null && answer.isNotEmpty) {
        await _saveMessage('ai', answer);
      }
    } catch (error) {
      debugPrint('OPTIMAL AI request failed: $error');
      if (!mounted) return;

      setState(() {
        _addRetryableError(message, _friendlyError(error));
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSending = false;
        });
      }
    }
  }

  String _plainText(String value) => value
      .replaceAll(RegExp(r'^#{1,6}\s*', multiLine: true), '')
      .replaceAll('**', '')
      .replaceAll(RegExp(r'^\*\s+', multiLine: true), '• ')
      .trim();

  bool _needsLiveVerification(String prompt) {
    final value = prompt.toLowerCase();
    final hasTimeCue = RegExp(
      r'\b(current|currently|latest|today|now|right now|recent|newest|this year)\b',
    ).hasMatch(value);
    final changingTopic = RegExp(
      r'\b(president|prime minister|governor|leader|news|headline|price|cost|weather|temperature|score|match|game|exchange rate|currency rate|stock|crypto)\b',
    ).hasMatch(value);
    final asksCurrentLeader = RegExp(
      r'\bwho is (the )?(president|prime minister|governor|head of state)\b',
    ).hasMatch(value);
    final asksHistoricalDate = RegExp(r'\b(19|20)\d{2}\b').hasMatch(value);
    return (hasTimeCue && changingTopic) ||
        (asksCurrentLeader && !asksHistoricalDate);
  }

  String _answerWithSources(
    GenerateContentResponse response,
    bool usesLiveSearch,
  ) {
    final answer = response.text ?? '';
    if (!usesLiveSearch || response.candidates.isEmpty) return answer;

    final sources = <String>[];
    final seenUris = <String>{};
    final chunks = response.candidates.first.groundingMetadata?.groundingChunks ??
        const <GroundingChunk>[];
    for (final chunk in chunks) {
      final web = chunk.web;
      final uri = web?.uri?.trim();
      if (uri == null || uri.isEmpty || !seenUris.add(uri)) continue;
      final title = web?.title?.trim();
      sources.add(title == null || title.isEmpty ? uri : '$title\n$uri');
    }

    if (sources.isEmpty) return answer;
    return '$answer\n\nLive sources checked:\n${sources.map((source) => '• $source').join('\n')}';
  }

  Content _contentForMessage(String prompt, PlatformFile? attachment) {
    if (attachment == null) return Content.text(prompt);

    final extension = attachment.extension?.toLowerCase();
    final bytes = attachment.bytes!;
    if (_isTextFile(extension)) {
      final documentText = utf8.decode(bytes, allowMalformed: true);
      return Content.multi([
        TextPart('$prompt\n\nFile: ${attachment.name}\n\n$documentText'),
      ]);
    }

    return Content.multi([
      TextPart(prompt),
      InlineDataPart(
        extension == 'pdf' ? 'application/pdf' : _imageMimeType(extension),
        bytes,
      ),
    ]);
  }

  bool _isTextFile(String? extension) =>
      extension == 'txt' || extension == 'md' || extension == 'csv';

  bool _isImageFile(String? extension) =>
      extension == 'jpg' ||
      extension == 'jpeg' ||
      extension == 'png' ||
      extension == 'webp' ||
      extension == 'gif';

  String _imageMimeType(String? extension) =>
      switch (extension?.toLowerCase()) {
        'png' => 'image/png',
        'webp' => 'image/webp',
        'gif' => 'image/gif',
        _ => 'image/jpeg',
      };

  Future<void> _pickAttachment() async {
    if (_isSending) return;
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: [
        'jpg',
        'jpeg',
        'png',
        'webp',
        'gif',
        'pdf',
        'txt',
        'md',
        'csv',
      ],
      withData: true,
    );
    if (!mounted || result == null || result.files.isEmpty) return;
    final file = result.files.single;
    if (file.bytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not read that file. Please try another.'),
        ),
      );
      return;
    }
    if (file.size > 15 * 1024 * 1024) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose a file smaller than 15 MB.')),
      );
      return;
    }
    if (_isTextFile(file.extension?.toLowerCase()) && file.size > 1024 * 1024) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Text files must be smaller than 1 MB.')),
      );
      return;
    }
    setState(() => _attachment = file);
  }

  Future<GenerateContentResponse> _sendWithRetry(Content message) async {
    const maxAttempts = 3;

    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        return await _chat.sendMessage(message);
      } catch (error) {
        if (attempt == maxAttempts || !_isTemporaryFailure(error)) {
          rethrow;
        }

        // Wait 2 seconds, then 5 seconds before the final attempt.
        await Future<void>.delayed(Duration(seconds: attempt == 1 ? 2 : 5));
      }
    }

    throw StateError('The AI request ended without a response.');
  }

  Future<GenerateContentResponse> _sendGroundedWithRetry(Content message) async {
    const maxAttempts = 3;

    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        return await _groundedModel.generateContent([message]);
      } catch (error) {
        if (attempt == maxAttempts || !_isTemporaryFailure(error)) {
          rethrow;
        }
        await Future<void>.delayed(Duration(seconds: attempt == 1 ? 2 : 5));
      }
    }

    throw StateError('The live-search request ended without a response.');
  }

  bool _isTemporaryFailure(Object error) {
    final details = error.toString().toLowerCase();
    return details.contains('429') ||
        details.contains('500') ||
        details.contains('502') ||
        details.contains('503') ||
        details.contains('504') ||
        details.contains('unavailable') ||
        details.contains('resource_exhausted') ||
        details.contains('deadline') ||
        details.contains('timed out') ||
        details.contains('timeout') ||
        details.contains('socketexception') ||
        details.contains('failed to fetch') ||
        details.contains('networkerror');
  }

  String _friendlyError(Object error) {
    final details = error.toString().toLowerCase();

    if (details.contains('app check') || details.contains('appcheck')) {
      return 'Firebase blocked the AI request. Check App Check for the web app and make sure Firebase AI Logic is allowed for this app.';
    }
    if (details.contains('429') ||
        details.contains('quota') ||
        details.contains('resource_exhausted')) {
      return 'The AI service is at its current usage limit. Wait a little, then tap “Try again”.';
    }
    if (details.contains('403') || details.contains('permission_denied')) {
      return 'Firebase rejected the AI request. Check the OPTIMAL AI error in the app terminal; it will show whether this is AI Logic access, project permissions, or App Check.';
    }
    if (details.contains('500') ||
        details.contains('502') ||
        details.contains('503') ||
        details.contains('504') ||
        details.contains('unavailable') ||
        details.contains('deadline')) {
      return 'The AI service is busy or taking too long. I retried twice; wait a minute and tap “Try again”.';
    }
    if (details.contains('socketexception') ||
        details.contains('failed to fetch') ||
        details.contains('networkerror')) {
      return 'The app could not reach the AI service. Check your internet connection, then tap “Try again”.';
    }

    return 'The AI tutor could not answer this time. Tap “Try again”. If it keeps happening, share the error shown in the app terminal.';
  }

  void _addRetryableError(String question, String message) {
    _messages.add({
      'sender': 'error',
      'message': message,
      'retryMessage': question,
    });
  }

  Future<void> _toggleVoiceInput() async {
    if (_isSending || _isStartingVoiceInput) return;

    if (_speechToText.isListening) {
      await _speechToText.stop();
      if (mounted) setState(() => _isListening = false);
      return;
    }

    setState(() => _isStartingVoiceInput = true);
    try {
      final available = await _speechToText.initialize(
        onStatus: (status) {
          if (!mounted) return;
          setState(() => _isListening = status == 'listening');
        },
        onError: (_) {
          if (!mounted) return;
          setState(() => _isListening = false);
          _showVoiceInputMessage(
            'Speech recognition stopped. Check microphone access and try again.',
          );
        },
      );

      if (!available) {
        _showVoiceInputMessage(
          'Speech recognition is unavailable. Allow microphone access or type your question.',
        );
        return;
      }

      await _speechToText.listen(
        onResult: (result) {
          if (!mounted) return;
          final recognizedText = result.recognizedWords;
          _messageController.value = TextEditingValue(
            text: recognizedText,
            selection: TextSelection.collapsed(offset: recognizedText.length),
          );
          setState(() => _isListening = _speechToText.isListening);
        },
        listenFor: const Duration(seconds: 45),
        pauseFor: const Duration(seconds: 3),
        partialResults: true,
      );
      if (mounted) {
        setState(() => _isListening = _speechToText.isListening);
      }
    } catch (error) {
      debugPrint('OPTIMAL voice input failed: $error');
      _showVoiceInputMessage(
        'Could not start voice input. Check microphone permission, then try again.',
      );
    } finally {
      if (mounted) setState(() => _isStartingVoiceInput = false);
    }
  }

  void _showVoiceInputMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _clearConversation() {
    setState(() {
      _messages.clear();
      _chat = _model.startChat();
      _conversationId = null;
    });
  }

  CollectionReference<Map<String, dynamic>>? get _conversationCollection {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('ai_conversations');
  }

  Future<void> _saveMessage(String sender, String message) async {
    final conversations = _conversationCollection;
    if (conversations == null) return;

    try {
      if (_conversationId == null) {
        final title = sender == 'user' ? message : 'New conversation';
        final conversation = await conversations.add({
          'title': title.length > 60 ? '${title.substring(0, 57)}…' : title,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        _conversationId = conversation.id;
      }

      final conversation = conversations.doc(_conversationId);
      await conversation.collection('messages').add({
        'sender': sender,
        'message': message,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await conversation.update({'updatedAt': FieldValue.serverTimestamp()});
    } catch (error) {
      debugPrint('OPTIMAL chat history save failed: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save this conversation to your account.'),
          ),
        );
      }
    }
  }

  Future<void> _showConversationHistory() async {
    final conversations = _conversationCollection;
    if (conversations == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sign in to save and view chat history.')),
      );
      return;
    }

    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (historyContext) => Scaffold(
          appBar: AppBar(
            title: const Text('Chat history'),
            actions: [
              TextButton.icon(
                onPressed: () => Navigator.pop(historyContext),
                icon: const Icon(Icons.add),
                label: const Text('New chat'),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                child: Text(
                  'Your conversations are saved to your account. Select one to continue where you left off.',
                  style: Theme.of(historyContext).textTheme.bodyMedium,
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: conversations
                      .orderBy('updatedAt', descending: true)
                      .limit(50)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return const Center(
                        child: Text('Could not load chat history.'),
                      );
                    }
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final docs = snapshot.data!.docs;
                    if (docs.isEmpty) {
                      return const Center(
                        child: Text(
                          'Your saved conversations will appear here.',
                        ),
                      );
                    }
                    return ListView.separated(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: docs.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final doc = docs[index];
                        final data = doc.data();
                        final timestamp = data['updatedAt'];
                        final updatedAt = timestamp is Timestamp
                            ? MaterialLocalizations.of(context)
                                  .formatShortDate(timestamp.toDate())
                            : '';
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 6,
                          ),
                          leading: const Icon(Icons.chat_bubble_outline),
                          title: Text(
                            data['title'] as String? ?? 'Conversation',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: updatedAt.isEmpty ? null : Text(updatedAt),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () {
                            Navigator.pop(historyContext);
                            unawaited(_loadConversation(doc.id));
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _loadConversation(String conversationId) async {
    final conversations = _conversationCollection;
    if (conversations == null || _isSending || _isLoadingConversation) return;

    setState(() => _isLoadingConversation = true);
    try {
      final query = await conversations
          .doc(conversationId)
          .collection('messages')
          .orderBy('createdAt')
          .get();
      final loaded = query.docs
          .map((doc) {
            final data = doc.data();
            return <String, String>{
              'sender': data['sender'] as String? ?? 'user',
              'message': data['message'] as String? ?? '',
            };
          })
          .where((message) => message['message']!.isNotEmpty)
          .toList();

      final history = loaded
          .where(
            (message) =>
                message['sender'] == 'user' || message['sender'] == 'ai',
          )
          .toList();
      final contextMessages = history.length > 20
          ? history.sublist(history.length - 20)
          : history;

      if (!mounted) return;
      setState(() {
        _conversationId = conversationId;
        _messages
          ..clear()
          ..addAll(loaded);
        _chat = _model.startChat(
          history: contextMessages.map((message) {
            final text = message['message']!;
            return message['sender'] == 'ai'
                ? Content.model([TextPart(text)])
                : Content.text(text);
          }).toList(),
        );
      });
    } catch (error) {
      debugPrint('OPTIMAL chat history load failed: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open that conversation.')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoadingConversation = false);
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    unawaited(_speechToText.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF7C5CFF), Color(0xFF00D4FF)],
                ),
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(
                Icons.auto_awesome,
                color: Colors.white,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'OPTIMAL',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.25,
                  ),
                ),
                RichText(
                  text: TextSpan(
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                    children: [
                      TextSpan(
                        text: 'Lyra',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -.2,
                        ),
                      ),
                      const TextSpan(text: '  Your learning companion'),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Conversation history',
            onPressed: _isSending || _isLoadingConversation
                ? null
                : _showConversationHistory,
            icon: const Icon(Icons.history),
          ),
          IconButton(
            tooltip: 'New conversation',
            onPressed: _isSending ? null : _clearConversation,
            icon: const Icon(Icons.add),
          ),
          IconButton(
            tooltip: 'Settings',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => SettingsScreen(
                  themeMode: widget.themeMode,
                  onThemeModeChanged: widget.onThemeModeChanged,
                ),
              ),
            ),
            icon: const Icon(Icons.settings_outlined),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _messages.isEmpty
                ? _buildWelcome(context, colorScheme, isDark)
                : _buildConversation(context, colorScheme, isDark),
          ),
          _buildInputArea(context, colorScheme, isDark),
        ],
      ),
    );
  }

  Widget _buildWelcome(
    BuildContext context,
    ColorScheme colorScheme,
    bool isDark,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF30236B),
                  Color(0xFF171431),
                  Color(0xFF12304A),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: colorScheme.primary.withValues(alpha: .28),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .10),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.auto_awesome,
                        size: 15,
                        color: Color(0xFF75E8FF),
                      ),
                      SizedBox(width: 7),
                      Text(
                        'YOUR STUDY COMPANION',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: .8,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'What do you want to learn?',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: Colors.white,
                    fontSize: 27,
                    height: 1.12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.65,
                  ),
                ),
                const SizedBox(height: 9),
                Text(
                  'Ask a question, share a file, or choose a starter below. We’ll work through it together.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: .76),
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Try asking',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -.3),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _suggestionCard(
                context,
                icon: Icons.calculate_outlined,
                title: 'Explain a concept',
                message: 'Explain this concept to me simply',
              ),
              _suggestionCard(
                context,
                icon: Icons.menu_book_outlined,
                title: 'Study help',
                message: 'Help me create a study plan',
              ),
              _suggestionCard(
                context,
                icon: Icons.code_outlined,
                title: 'Programming',
                message: 'Teach me programming from the beginning',
              ),
              _suggestionCard(
                context,
                icon: Icons.lightbulb_outline,
                title: 'Get an idea',
                message: 'Give me ideas for a project',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _suggestionCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String message,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return SizedBox(
      width: MediaQuery.sizeOf(context).width < 420
          ? MediaQuery.sizeOf(context).width - 40
          : 190,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: _isSending
            ? null
            : () {
                _messageController.text = message;
                _sendMessage();
              },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: colorScheme.outline.withValues(alpha: 0.22),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: colorScheme.primary.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: colorScheme.primary, size: 21),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Tap to start',
                style: TextStyle(
                  fontSize: 11,
                  color: colorScheme.onSurface.withValues(alpha: 0.55),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildConversation(
    BuildContext context,
    ColorScheme colorScheme,
    bool isDark,
  ) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
      itemCount: _messages.length,
      itemBuilder: (context, index) {
        final message = _messages[index];
        final isUser = message['sender'] == 'user';
        final retryMessage = message['retryMessage'];

        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Row(
            mainAxisAlignment: isUser
                ? MainAxisAlignment.end
                : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isUser)
                Container(
                  width: 34,
                  height: 34,
                  margin: const EdgeInsets.only(right: 9),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF7C5CFF), Color(0xFF00D4FF)],
                    ),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(
                    Icons.auto_awesome,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 13,
                  ),
                  decoration: BoxDecoration(
                    gradient: isUser
                        ? const LinearGradient(
                            colors: [Color(0xFF7C5CFF), Color(0xFF6350E8)],
                          )
                        : null,
                    color: isUser
                        ? null
                        : isDark
                        ? const Color(0xFF1C1A44)
                        : Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(18),
                      topRight: const Radius.circular(18),
                      bottomLeft: Radius.circular(isUser ? 18 : 4),
                      bottomRight: Radius.circular(isUser ? 4 : 18),
                    ),
                    border: !isUser
                        ? Border.all(
                            color: colorScheme.outline.withValues(alpha: 0.12),
                          )
                        : null,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        message['message']!,
                        style: TextStyle(
                          color: isUser ? Colors.white : colorScheme.onSurface,
                          fontSize: 14,
                          height: 1.45,
                        ),
                      ),
                      if (!isUser && retryMessage != null) ...[
                        const SizedBox(height: 6),
                        TextButton.icon(
                          onPressed: _isSending
                              ? null
                              : () => _sendMessage(retryMessage: retryMessage),
                          icon: const Icon(Icons.refresh, size: 18),
                          label: const Text('Try again'),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInputArea(
    BuildContext context,
    ColorScheme colorScheme,
    bool isDark,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF100F2E) : const Color(0xFFF3F1FF),
        border: Border(
          top: BorderSide(color: colorScheme.outline.withValues(alpha: 0.1)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            IconButton(
              tooltip: 'Attach an image or PDF',
              onPressed: _isSending ? null : _pickAttachment,
              icon: Icon(Icons.attach_file_rounded, color: colorScheme.primary),
            ),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_attachment != null)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: InputChip(
                        avatar:
                            _isImageFile(_attachment!.extension?.toLowerCase())
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: Image.memory(
                                  _attachment!.bytes!,
                                  width: 30,
                                  height: 30,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) =>
                                      const Icon(
                                        Icons.image_outlined,
                                        size: 18,
                                      ),
                                ),
                              )
                            : Icon(
                                _attachment!.extension?.toLowerCase() == 'pdf'
                                    ? Icons.picture_as_pdf_outlined
                                    : Icons.text_snippet_outlined,
                                size: 18,
                              ),
                        label: Text(
                          _attachment!.name,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onDeleted: _isSending
                            ? null
                            : () => setState(() => _attachment = null),
                      ),
                    ),
                  TextField(
                    controller: _messageController,
                    minLines: 1,
                    maxLines: 5,
                    textInputAction: TextInputAction.newline,
                    decoration: InputDecoration(
                      hintText: _isListening
                          ? 'Listening… speak now'
                          : 'Ask Lyra anything...',
                      filled: true,
                      fillColor: isDark
                          ? const Color(0xFF1C1A44)
                          : Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 14,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              tooltip: _isListening ? 'Stop listening' : 'Speak your question',
              onPressed: _isSending || _isStartingVoiceInput
                  ? null
                  : _toggleVoiceInput,
              icon: _isStartingVoiceInput
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      _isListening ? Icons.mic : Icons.mic_none,
                      color: _isListening
                          ? Colors.redAccent
                          : colorScheme.primary,
                    ),
            ),
            Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF7C5CFF), Color(0xFF00D4FF)],
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: IconButton(
                tooltip: 'Send',
                onPressed: _isSending ? null : _sendMessage,
                icon: _isSending
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.arrow_upward, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
