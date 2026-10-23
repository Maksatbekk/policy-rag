import 'package:flutter/material.dart';

import '../models/ask_response.dart';
import '../theme/app_theme.dart';
import 'app_card.dart';
import 'pressable.dart';
import 'section_label.dart';
import 'source_sheet.dart';

/// The answer text with tappable [n] pills, followed by its list of sources.
class AnswerCard extends StatelessWidget {
  const AnswerCard({super.key, required this.text, required this.citations});

  final String text;
  final List<Citation> citations;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(TextSpan(children: _spans()), style: AppTextStyles.of(context).body),
          if (citations.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            const SectionLabel('Sources'),
            const SizedBox(height: AppSpacing.xs),
            for (final c in citations) _SourceRow(c),
          ],
        ],
      ),
    );
  }

  /// Splits the answer on [n] / [n, m] markers; known numbers become tappable pills.
  List<InlineSpan> _spans() {
    final byNumber = {for (final c in citations) c.n: c};
    final spans = <InlineSpan>[];
    var last = 0;
    for (final match in RegExp(r'\[(\d+(?:\s*,\s*\d+)*)\]').allMatches(text)) {
      final numbers = match.group(1)!.split(',').map((s) => int.parse(s.trim()));
      if (!numbers.every(byNumber.containsKey)) continue; // leave unknown markers as text
      spans.add(TextSpan(text: text.substring(last, match.start)));
      for (final n in numbers) {
        spans.add(WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: _CitationPill(byNumber[n]!),
        ));
      }
      last = match.end;
    }
    spans.add(TextSpan(text: text.substring(last)));
    return spans;
  }
}

class _CitationPill extends StatelessWidget {
  const _CitationPill(this.citation);

  final Citation citation;

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.of(context).accent;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Pressable(
        onTap: () => showSourceSheet(context, citation),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(AppRadius.small),
          ),
          child: Text(
            '${citation.n}',
            style: AppTextStyles.of(context).micro.copyWith(color: accent),
          ),
        ),
      ),
    );
  }
}

class _SourceRow extends StatelessWidget {
  const _SourceRow(this.citation);

  final Citation citation;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles = AppTextStyles.of(context);
    // The page is shown as its own caption, so drop the " · p.N" suffix from the label
    final title = citation.label.replaceFirst(' · p.${citation.pages}', '');

    return Pressable(
      onTap: () => showSourceSheet(context, citation),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            Container(
              width: 22,
              height: 22,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.accent.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Text(
                '${citation.n}',
                style: styles.micro.copyWith(color: colors.accent),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: styles.subhead.copyWith(height: 1.3),
              ),
            ),
            if (citation.pages.isNotEmpty) ...[
              const SizedBox(width: AppSpacing.sm),
              Text('p.${citation.pages}', style: styles.caption),
            ],
          ],
        ),
      ),
    );
  }
}
