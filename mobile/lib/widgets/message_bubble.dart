import 'package:flutter/material.dart';

import '../models/chat_message.dart';
import 'source_sheet.dart';

class MessageBubble extends StatelessWidget {
  const MessageBubble(this.m, {super.key, this.onRetry});

  final ChatMessage m;

  /// Shown as a Retry button on error messages.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final bg = m.isUser
        ? scheme.primary
        : m.isError
            ? scheme.errorContainer
            : m.refused
                ? scheme.surfaceContainerHighest
                : scheme.secondaryContainer;
    final fg = m.isUser
        ? scheme.onPrimary
        : m.isError
            ? scheme.onErrorContainer
            : scheme.onSurface;

    return Align(
      alignment: m.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(12),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.82),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (m.refused)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.info_outline, size: 16, color: fg),
                  const SizedBox(width: 6),
                  Text('Not found in the catalog',
                      style: TextStyle(fontWeight: FontWeight.w600, color: fg)),
                ]),
              ),
            SelectableText(m.text, style: TextStyle(color: fg, height: 1.35)),
            if (m.citations.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text('Sources', style: text.labelMedium?.copyWith(color: fg)),
              const SizedBox(height: 2),
              for (final c in m.citations)
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => showSourceSheet(context, c),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(children: [
                      Expanded(
                        child: Text('[${c.n}] ${c.label}',
                            style: text.bodySmall?.copyWith(
                                color: fg, decoration: TextDecoration.underline)),
                      ),
                      Icon(Icons.chevron_right, size: 16, color: fg),
                    ]),
                  ),
                ),
            ],
            if (m.isError && onRetry != null) ...[
              const SizedBox(height: 4),
              TextButton.icon(
                onPressed: onRetry,
                style: TextButton.styleFrom(foregroundColor: fg, padding: EdgeInsets.zero),
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Retry'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
