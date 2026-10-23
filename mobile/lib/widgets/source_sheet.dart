import 'package:flutter/material.dart';

import '../models/ask_response.dart';
import '../theme/app_theme.dart';

/// Bottom sheet with the full details of one [n] citation.
void showSourceSheet(BuildContext context, Citation c) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) {
      final colors = AppColors.of(context);
      final styles = AppTextStyles.of(context);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Source [${c.n}]', style: styles.sectionLabel.copyWith(color: colors.accent)),
              const SizedBox(height: AppSpacing.xs + 2),
              Text(c.label, style: styles.title),
              const SizedBox(height: AppSpacing.page),
              _Detail(label: 'Section', value: c.section),
              if (c.pages.isNotEmpty) _Detail(label: 'Page', value: c.pages),
              const _Detail(label: 'Document', value: 'NAU Academic Catalog 2026–27'),
              if (c.chunkId != null) _Detail(label: 'Passage ID', value: c.chunkId!),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Look up this section and page in the official catalog to read the full policy.',
                style: styles.caption,
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _Detail extends StatelessWidget {
  const _Detail({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final styles = AppTextStyles.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md + 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: styles.caption),
          const SizedBox(height: 2),
          SelectableText(value, style: styles.callout),
        ],
      ),
    );
  }
}
