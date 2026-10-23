import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'app_card.dart';

/// Icon + title + message layout shared by the refusal and error cards.
class NoticeCard extends StatelessWidget {
  const NoticeCard({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.text,
    this.footer,
  });

  final IconData icon;
  final Color color; // icon and title
  final String title;
  final String text;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final styles = AppTextStyles.of(context);
    return AppCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: color),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: styles.bodyStrong.copyWith(color: color)),
                if (text.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(text, style: styles.body),
                ],
                ?footer,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Shown when the backend refuses because the catalog doesn't cover the question.
class RefusalCard extends StatelessWidget {
  const RefusalCard({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return NoticeCard(
      icon: Icons.info_outline,
      color: colors.textMuted,
      title: 'Not in the catalog',
      text: text,
      footer: Padding(
        padding: const EdgeInsets.only(top: AppSpacing.sm),
        child: Text(
          "Try rephrasing, or contact the Registrar's Office.",
          style: AppTextStyles.of(context).caption,
        ),
      ),
    );
  }
}
