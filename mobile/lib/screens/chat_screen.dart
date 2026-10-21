import 'package:flutter/material.dart';

import '../models/ask_response.dart';
import '../services/api_client.dart';

class ChatMessage {
  ChatMessage.user(this.text)
      : isUser = true, citations = const [], refused = false, isError = false;
  ChatMessage.assistant(AskResponse r)
      : text = r.answer, isUser = false, citations = r.citations, refused = r.refused, isError = false;
  ChatMessage.error(this.text)
      : isUser = false, citations = const [], refused = false, isError = true;

  final String text;
  final bool isUser;
  final List<Citation> citations;
  final bool refused;
  final bool isError;
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _api = ApiClient();
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final _messages = <ChatMessage>[];
  bool _loading = false;

  static const _suggestions = [
    'How many credits do I need to be full-time?',
    'What is the last day to drop a class with a W this fall?',
    'What happens if my GPA drops below 3.0?',
  ];

  Future<void> _send([String? preset]) async {
    final question = (preset ?? _controller.text).trim();
    if (question.length < 3 || _loading) return;
    _controller.clear();
    setState(() {
      _messages.add(ChatMessage.user(question));
      _loading = true;
    });
    _scrollToEnd();
    try {
      final r = await _api.ask(question);
      setState(() => _messages.add(ChatMessage.assistant(r)));
    } catch (_) {
      setState(() => _messages.add(
          ChatMessage.error("Couldn't reach the server. Is the backend running?")));
    } finally {
      setState(() => _loading = false);
      _scrollToEnd();
    }
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('NAU Policy Assistant')),
      body: Column(
        children: [
          Expanded(
            child: _messages.isEmpty
                ? _EmptyState(suggestions: _suggestions, onTap: _send)
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.all(12),
                    itemCount: _messages.length + (_loading ? 1 : 0),
                    itemBuilder: (context, i) => i == _messages.length
                        ? const _TypingBubble()
                        : _MessageBubble(_messages[i]),
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: 'Ask about a graduate policy…',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _loading ? null : () => _send(),
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble(this.m);
  final ChatMessage m;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final bg = m.isUser
        ? scheme.primary
        : m.isError
            ? scheme.errorContainer
            : m.refused
                ? scheme.surfaceContainerHighest
                : scheme.secondaryContainer;
    final fg = m.isUser
        ? scheme.onPrimary
        : m.isError
            ? scheme.onErrorContainer
            : scheme.onSurface;

    return Align(
      alignment: m.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(12),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.82),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (m.refused)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.info_outline, size: 16, color: fg),
                  const SizedBox(width: 6),
                  Text('Not found in the catalog',
                      style: TextStyle(fontWeight: FontWeight.w600, color: fg)),
                ]),
              ),
            SelectableText(m.text, style: TextStyle(color: fg, height: 1.35)),
            if (m.citations.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text('Sources', style: text.labelMedium?.copyWith(color: fg)),
              const SizedBox(height: 4),
              for (final c in m.citations)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text('[${c.n}] ${c.label}',
                      style: text.bodySmall?.copyWith(color: fg)),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.secondaryContainer,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Row(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
          SizedBox(width: 10),
          Text('Searching the catalog…'),
        ]),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.suggestions, required this.onTap});
  final List<String> suggestions;
  final void Function(String) onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.school_outlined, size: 48, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 12),
          Text('Ask about NAU graduate policies', style: text.titleMedium),
          const SizedBox(height: 6),
          Text('Answers come only from the official catalog, with sources.',
              style: text.bodyMedium, textAlign: TextAlign.center),
          const SizedBox(height: 20),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              for (final s in suggestions) ActionChip(label: Text(s), onPressed: () => onTap(s)),
            ],
          ),
        ]),
      ),
    );
  }
}
