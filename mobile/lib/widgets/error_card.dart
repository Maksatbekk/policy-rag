import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'app_buttons.dart';
import 'refusal_card.dart';

/// Shown when the request failed (timeout, server down, bad response), with Retry.
class ErrorCard extends StatelessWidget {
  const ErrorCard({super.key, required this.text, this.onRetry});

  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return NoticeCard(
      icon: Icons.error_outline,
      color: colors.danger,
      title: "Couldn't get an answer",
      text: text,
      footer: onRetry == null
          ? null
          : Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: AppTextButton(
                label: 'Retry',
                icon: Icons.refresh,
                onTap: onRetry,
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              ),
            ),
    );
  }
}
