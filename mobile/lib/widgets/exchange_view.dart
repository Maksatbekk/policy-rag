import 'package:flutter/material.dart';

import '../models/chat_message.dart';
import '../theme/app_theme.dart';
import 'answer_card.dart';
import 'error_card.dart';
import 'question_heading.dart';
import 'refusal_card.dart';

/// Renders one ChatMessage: the question as a heading, or the matching answer/refusal/error card.
class ExchangeView extends StatelessWidget {
  const ExchangeView(this.message, {super.key, this.onRetry, this.reveal = false});

  final ChatMessage message;

  /// Play the answer's word-by-word reveal (a newly arrived answer on the Ask tab).
  final bool reveal;

  /// Retry button on error cards.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final m = message;
    if (m.isUser) return QuestionHeading(m.text);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: m.isError
          ? ErrorCard(text: m.text, onRetry: onRetry)
          : m.refused
              ? RefusalCard(text: m.text)
              : AnswerCard(text: m.text, citations: m.citations, reveal: reveal),
    );
  }
}
