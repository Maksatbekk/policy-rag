import 'package:flutter/material.dart';

import '../models/ask_response.dart';
import '../theme/app_theme.dart';
import '../theme/motion.dart';
import 'app_card.dart';
import 'pressable.dart';
import 'section_label.dart';
import 'source_sheet.dart';

/// The answer text with tappable [n] pills, followed by its list of sources.
///
/// With [reveal], a newly arrived answer writes itself in: words fade in one after
/// another, then the sources follow row by row. The card keeps its final size from
/// the first frame, so nothing below it jumps. Reduce motion shows it all at once.
class AnswerCard extends StatefulWidget {
  const AnswerCard({super.key, required this.text, required this.citations, this.reveal = false});

  final String text;
  final List<Citation> citations;
  final bool reveal;

  @override
  State<AnswerCard> createState() => _AnswerCardState();
}

class _AnswerCardState extends State<AnswerCard> with SingleTickerProviderStateMixin {
  // Upper bound for the text part, so long answers don't take longer to appear
  static const _maxTextMs = 1200;

  late final _controller = AnimationController(vsync: this);
  late List<_Piece> _pieces = _split(widget.text, widget.citations);
  bool _started = false;

  // Timeline in milliseconds, worked out once the motion settings are known
  double _stagger = 0, _fade = 0, _sourcesStart = 0, _rowStagger = 0, _total = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final motion = Motion.of(context);
    _fade = motion.reveal.inMilliseconds.toDouble();
    if (!widget.reveal || _fade == 0) {
      _controller.value = 1; // _total stays 0: everything is fully shown
      return;
    }
    final count = _pieces.length;
    _stagger = count <= 1
        ? 0
        : (motion.stagger.inMilliseconds.toDouble()).clamp(0, (_maxTextMs - _fade) / (count - 1));
    final textEnd = (count - 1) * _stagger + _fade;
    _sourcesStart = textEnd - _fade * 0.4; // sources begin as the last words settle
    _rowStagger = _fade / 4;
    _total = widget.citations.isEmpty
        ? textEnd
        : _sourcesStart + widget.citations.length * _rowStagger + _fade;
    _controller
      ..duration = Duration(milliseconds: _total.ceil())
      ..forward();
  }

  @override
  void didUpdateWidget(AnswerCard old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text || old.citations != widget.citations) {
      _pieces = _split(widget.text, widget.citations);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// 0..1 visibility of something that starts fading in at [startMs].
  double _shown(double startMs) {
    if (_total == 0) return 1;
    final t = _controller.value * _total;
    return Curves.easeOut.transform(((t - startMs) / _fade).clamp(0.0, 1.0));
  }

  @override
  Widget build(BuildContext context) {
    final body = AppTextStyles.of(context).body;
    final color = body.color!;

    return AppCard(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text.rich(
              TextSpan(children: [
                for (var i = 0; i < _pieces.length; i++)
                  _pieces[i].span(color, _shown(i * _stagger)),
              ]),
              style: body,
            ),
            if (widget.citations.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.lg),
              _Rise(
                shown: _shown(_sourcesStart),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Divider(height: 1),
                    const SizedBox(height: AppSpacing.md),
                    _SourcesHeader(count: widget.citations.length),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              for (var j = 0; j < widget.citations.length; j++)
                _Rise(
                  shown: _shown(_sourcesStart + (j + 1) * _rowStagger),
                  child: Column(
                    children: [
                      // Hairline between rows, lined up with the titles
                      if (j > 0) const Divider(height: 1, indent: _SourceRow.textIndent),
                      _SourceRow(widget.citations[j]),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  /// Splits the answer into words and [n] / [n, m] markers; known numbers become
  /// tappable pills, unknown markers stay as text.
  static List<_Piece> _split(String text, List<Citation> citations) {
    final byNumber = {for (final c in citations) c.n: c};
    final pieces = <_Piece>[];
    void addWords(String s) {
      for (final w in RegExp(r'\s*\S+\s*|\s+').allMatches(s)) {
        pieces.add(_Piece.text(w.group(0)!));
      }
    }

    var last = 0;
    for (final match in RegExp(r'\[(\d+(?:\s*,\s*\d+)*)\]').allMatches(text)) {
      final numbers = match.group(1)!.split(',').map((s) => int.parse(s.trim()));
      if (!numbers.every(byNumber.containsKey)) continue;
      addWords(text.substring(last, match.start));
      for (final n in numbers) {
        pieces.add(_Piece.citation(byNumber[n]!));
      }
      last = match.end;
    }
    addWords(text.substring(last));
    return pieces;
  }
}

/// One word (with its surrounding spaces) or one citation pill of an answer.
class _Piece {
  const _Piece.text(String this.text) : citation = null;
  const _Piece.citation(Citation this.citation) : text = null;

  final String? text;
  final Citation? citation;

  InlineSpan span(Color color, double shown) {
    if (text != null) {
      return TextSpan(text: text, style: TextStyle(color: color.withValues(alpha: color.a * shown)));
    }
    return WidgetSpan(
      alignment: PlaceholderAlignment.middle,
      child: Opacity(opacity: shown, child: _CitationPill(citation!)),
    );
  }
}

/// Fades in and rises a few pixels as [shown] goes from 0 to 1.
class _Rise extends StatelessWidget {
  const _Rise({required this.shown, required this.child});

  final double shown;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (shown >= 1) return child;
    return Opacity(
      opacity: shown,
      child: Transform.translate(offset: Offset(0, AppSpacing.sm * (1 - shown)), child: child),
    );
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

/// Book icon, "SOURCES" label and a pill with the number of sources.
class _SourcesHeader extends StatelessWidget {
  const _SourcesHeader({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Row(
      children: [
        Icon(Icons.menu_book_outlined, size: 16, color: colors.textMuted),
        const SizedBox(width: AppSpacing.sm),
        const SectionLabel('Sources'),
        const SizedBox(width: AppSpacing.sm),
        _Pill(
          background: colors.accent.withValues(alpha: 0.12),
          child: Text('$count',
              style: AppTextStyles.of(context).micro.copyWith(color: colors.accent)),
        ),
      ],
    );
  }
}

/// One source: number badge, section name over where it sits, page pill, chevron.
/// Tapping opens the source sheet.
class _SourceRow extends StatelessWidget {
  const _SourceRow(this.citation);

  final Citation citation;

  static const _badge = 24.0;

  /// Where the title starts (badge + gap), for the hairlines between rows.
  static const textIndent = _badge + AppSpacing.md;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles = AppTextStyles.of(context);

    return Semantics(
      button: true,
      label: 'Source ${citation.n}: ${citation.label}',
      excludeSemantics: true,
      child: Pressable(
        onTap: () => showSourceSheet(context, citation),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md - 2),
          child: Row(
            children: [
              Container(
                width: _badge,
                height: _badge,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.accent.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Text('${citation.n}', style: styles.micro.copyWith(color: colors.accent)),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      citation.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: styles.subhead.copyWith(fontWeight: FontWeight.w600, height: 1.3),
                    ),
                    const SizedBox(height: 2),
                    Text(citation.subtitle,
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: styles.caption),
                  ],
                ),
              ),
              if (citation.pages.isNotEmpty) ...[
                const SizedBox(width: AppSpacing.sm),
                _Pill(
                  border: colors.divider,
                  child: Text('p.${citation.pages}',
                      style: styles.footnote.copyWith(color: colors.textMuted)),
                ),
              ],
              const SizedBox(width: AppSpacing.xs),
              Icon(Icons.chevron_right, size: 18, color: colors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

/// Small capsule around a number or a page.
class _Pill extends StatelessWidget {
  const _Pill({required this.child, this.background, this.border});

  final Widget child;
  final Color? background;
  final Color? border;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm - 1, vertical: 2),
        decoration: BoxDecoration(
          color: background,
          border: border == null ? null : Border.all(color: border!),
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: child,
      );
}
