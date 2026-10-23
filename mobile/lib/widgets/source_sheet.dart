import 'package:flutter/material.dart';

import '../models/ask_response.dart';

/// Bottom sheet with the full details of one [n] citation.
void showSourceSheet(BuildContext context, Citation c) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) {
      final text = Theme.of(context).textTheme;
      final scheme = Theme.of(context).colorScheme;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Source [${c.n}]', style: text.labelLarge?.copyWith(color: scheme.primary)),
              const SizedBox(height: 6),
              Text(c.label, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 20),
              _Detail(label: 'Section', value: c.section),
              if (c.pages.isNotEmpty) _Detail(label: 'Page', value: c.pages),
              _Detail(label: 'Document', value: 'NAU Academic Catalog 2026–27'),
              if (c.chunkId != null) _Detail(label: 'Passage ID', value: c.chunkId!),
              const SizedBox(height: 8),
              Text(
                'Look up this section and page in the official catalog to read the full policy.',
                style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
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
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: text.labelMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
          const SizedBox(height: 2),
          SelectableText(value, style: text.bodyLarge),
        ],
      ),
    );
  }
}
