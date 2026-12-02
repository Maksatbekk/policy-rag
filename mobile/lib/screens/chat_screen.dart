import 'dart:async';
import 'dart:io' show SocketException;

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../app_state.dart';
import '../models/chat_message.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';
import '../theme/motion.dart';
import '../widgets/app_buttons.dart';
import '../widgets/app_card.dart';
import '../widgets/exchange_view.dart';
import '../widgets/fade_slide_in.dart';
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
  // Messages that already played their entrance animation (so scrolling back doesn't replay it)
  final _shown = <ChatMessage>{};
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
        final duration = Motion.of(context).normal;
        if (duration == Duration.zero) {
          _scroll.jumpTo(_scroll.position.maxScrollExtent);
        } else {
          _scroll.animateTo(_scroll.position.maxScrollExtent, duration: duration, curve: Motion.curve);
        }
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
            AppIconButton(
              tooltip: 'New chat',
              onTap: _newChat,
              icon: const Icon(Icons.add_comment_outlined),
            ),
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.md),
            child: AppIconButton(
              tooltip: 'Profile',
              onTap: () => Navigator.of(context)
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
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    itemCount: _messages.length + (_loading ? 1 : 0),
                    itemBuilder: (context, i) {
                      if (i == _messages.length) return const FadeSlideIn(child: _LoadingCard());
                      final m = _messages[i];
                      final firstShow = _shown.add(m);
                      return FadeSlideIn(
                        key: ObjectKey(m),
                        animate: firstShow,
                        child: ExchangeView(
                          m,
                          reveal: firstShow,
                          onRetry: _loading ? null : () => _retry(m),
                        ),
                      );
                    },
                  ),
          ),
          SafeArea(top: false, child: _InputBar(controller: _controller, loading: _loading, onSend: _send)),
        ],
      ),
    );
  }
}

class _InputBar extends StatelessWidget {
  const _InputBar({required this.controller, required this.loading, required this.onSend});

  final TextEditingController controller;
  final bool loading;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      margin: const EdgeInsets.all(AppSpacing.md),
      padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.xs, 6, AppSpacing.xs),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSend(),
              style: AppTextStyles.of(context).callout,
              decoration: InputDecoration(
                hintText: 'Ask about a graduate policy…',
                hintStyle: AppTextStyles.of(context).callout.copyWith(color: colors.textMuted),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: ValueListenableBuilder(
              valueListenable: controller,
              builder: (context, value, _) => AppIconButton(
                tooltip: 'Send',
                filled: true,
                size: 40,
                onTap: value.text.trim().isEmpty || loading ? null : onSend,
                icon: const Icon(Icons.arrow_upward),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Placeholder answer card with pulsing lines while the backend searches.
class _LoadingCard extends StatefulWidget {
  const _LoadingCard();

  @override
  State<_LoadingCard> createState() => _LoadingCardState();
}

class _LoadingCardState extends State<_LoadingCard> with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(vsync: this);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // No pulsing when the user prefers reduced motion
    final pulse = Motion.of(context).pulse;
    if (pulse == Duration.zero) {
      _pulse.value = 1;
    } else if (!_pulse.isAnimating) {
      _pulse
        ..duration = pulse
        ..repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    Widget line(double widthFactor) => FractionallySizedBox(
          widthFactor: widthFactor,
          child: Container(
            height: 12,
            margin: const EdgeInsets.only(top: AppSpacing.md),
            decoration: BoxDecoration(
              // Muted text at low alpha reads on the surface card in both modes
              color: colors.textMuted.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(AppRadius.xs),
            ),
          ),
        );

    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.xl, AppSpacing.page, 0),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Searching the catalog…', style: AppTextStyles.of(context).caption),
            FadeTransition(
              opacity: Tween(begin: 0.35, end: 1.0).animate(_pulse),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [line(1), line(0.9), line(0.6)],
              ),
            ),
          ],
        ),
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
    final colors = AppColors.of(context);
    final styles = AppTextStyles.of(context);
    return Align(
      alignment: Alignment.bottomCenter,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.xl, AppSpacing.page, AppSpacing.sm),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ValueListenableBuilder(
              valueListenable: profile,
              builder: (context, p, _) => Text(
                p.firstName.isEmpty
                    ? 'Ask about NAU graduate policies'
                    : 'Hi ${p.firstName}, ask about NAU graduate policies',
                style: styles.pageTitle,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text('Cited answers from the official NAU catalog.',
                maxLines: 1, overflow: TextOverflow.ellipsis, style: styles.caption),
            const SizedBox(height: AppSpacing.xl),
            for (final s in suggestions)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: AppCard(
                  onTap: () => onTap(s),
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg, vertical: 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(s, style: styles.callout),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Icon(Icons.arrow_outward, size: 18, color: colors.accent),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
