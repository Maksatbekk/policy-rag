import 'dart:async';
import 'dart:io' show SocketException;

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../app_state.dart';
import '../models/chat_message.dart';
import '../services/api_client.dart';
import '../widgets/message_bubble.dart';
import '../widgets/profile_avatar.dart';
import 'profile_screen.dart';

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
    'Last day to drop with a W this fall?',
    'What happens if my GPA drops below 3.0?',
  ];

  Future<void> _send([String? preset]) async {
    final question = (preset ?? _controller.text).trim();
    if (question.length < 3 || _loading) return;
    _controller.clear();
    setState(() => _messages.add(ChatMessage.user(question)));
    await _ask(question);
  }

  Future<void> _retry(ChatMessage error) async {
    if (_loading) return;
    setState(() => _messages.remove(error));
    await _ask(error.retryQuestion!);
  }

  Future<void> _ask(String question) async {
    setState(() => _loading = true);
    _scrollToEnd();
    String? error;
    try {
      final r = await _api.ask(question);
      chatHistory.add(HistoryEntry(question: question, response: r, askedAt: DateTime.now()));
      setState(() => _messages.add(ChatMessage.assistant(r)));
    } on TimeoutException {
      error = 'The server took too long to answer. Try again in a moment.';
    } on SocketException {
      error = "Can't reach the server. Make sure the backend is running.";
    } on http.ClientException {
      error = "Can't reach the server. Make sure the backend is running.";
    } on ApiException catch (e) {
      error = 'The server had a problem answering this question ($e).';
    } catch (_) {
      error = "Something went wrong reading the server's response.";
    } finally {
      final message = error;
      setState(() {
        if (message != null) _messages.add(ChatMessage.error(message, retryQuestion: question));
        _loading = false;
      });
      _scrollToEnd();
    }
  }

  void _newChat() {
    _controller.clear();
    setState(() => _messages.clear());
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
      appBar: AppBar(
        title: const Text('NAU Policy Assistant'),
        actions: [
          if (_messages.isNotEmpty && !_loading)
            IconButton(
              tooltip: 'New chat',
              onPressed: _newChat,
              icon: const Icon(Icons.add_comment_outlined),
            ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton(
              tooltip: 'Profile',
              onPressed: () => Navigator.of(context)
                  .push(MaterialPageRoute<void>(builder: (_) => const ProfileScreen())),
              icon: const ProfileAvatar(),
            ),
          ),
        ],
      ),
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
                        : MessageBubble(
                            _messages[i],
                            onRetry: _loading ? null : () => _retry(_messages[i]),
                          ),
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
          ValueListenableBuilder(
            valueListenable: profile,
            builder: (context, p, _) => Text(
              p.firstName.isEmpty
                  ? 'Ask about NAU graduate policies'
                  : 'Hi ${p.firstName}, ask about NAU graduate policies',
              style: text.titleMedium,
              textAlign: TextAlign.center,
            ),
          ),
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
