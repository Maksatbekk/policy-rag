import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// The user's question above its answer: a navy bar on the left and the question
/// in the serif headline style. It marks where each exchange starts in a long
/// conversation.
class QuestionHeading extends StatelessWidget {
  const QuestionHeading(this.question, {super.key});

  final String question;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles = AppTextStyles.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.xl, AppSpacing.page, AppSpacing.md),
      child: Semantics(
        header: true,
        label: 'You asked: $question',
        excludeSemantics: true,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 3,
                decoration: BoxDecoration(
                  color: colors.accent,
                  borderRadius: BorderRadius.circular(AppRadius.xs),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(question, style: styles.headline.copyWith(height: 1.3)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
