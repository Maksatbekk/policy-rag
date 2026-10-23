import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// The user's question, shown as a plain heading above its answer.
class QuestionHeading extends StatelessWidget {
  const QuestionHeading(this.question, {super.key});

  final String question;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.xl, AppSpacing.page, AppSpacing.md),
      child: Text(
        question,
        style: AppTextStyles.of(context).title,
      ),
    );
  }
}
