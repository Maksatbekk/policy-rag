import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models/chat_message.dart';
import '../widgets/message_bubble.dart';
import '../widgets/section_label.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: chatHistory,
      builder: (context, _) {
        final entries = chatHistory.entries;
        final q = _query.toLowerCase();
        final filtered = entries
            .where((e) =>
                e.question.toLowerCase().contains(q) ||
                e.response.answer.toLowerCase().contains(q))
            .toList();
        final scheme = Theme.of(context).colorScheme;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Your history', style: TextStyle(fontWeight: FontWeight.w700)),
            actions: [
              if (entries.isNotEmpty)
                IconButton(
                  tooltip: 'Clear history',
                  onPressed: () => _confirmClear(context),
                  icon: const Icon(Icons.delete_outline),
                ),
            ],
          ),
          body: entries.isEmpty
              ? const _EmptyHistory()
              : ListView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                  children: [
                    TextField(
                      controller: _searchController,
                      onChanged: (value) => setState(() => _query = value.trim()),
                      decoration: InputDecoration(
                        hintText: 'Search questions and answers',
                        prefixIcon: const Icon(Icons.search),
                        filled: true,
                        fillColor: scheme.surfaceContainerLowest,
                        contentPadding: const EdgeInsets.symmetric(vertical: 14),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        const SectionLabel('Recent'),
                        const Spacer(),
                        Text(
                          '${filtered.length} ${filtered.length == 1 ? 'question' : 'questions'}',
                          style: Theme.of(context)
                              .textTheme
                              .labelMedium
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (filtered.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 44),
                        child: Center(child: Text('No matching questions')),
                      )
                    else
                      for (final entry in filtered)
                        _HistoryTile(
                          entry: entry,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(builder: (_) => _HistoryDetail(entry: entry)),
                          ),
                        ),
                    const SizedBox(height: 14),
                    Text(
                      'History is kept on this device until you close the app.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
        );
      },
    );
  }

  Future<void> _confirmClear(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear history?'),
        content: const Text('All saved questions and answers will be removed.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Clear')),
        ],
      ),
    );
    if (ok == true) {
      chatHistory.clear();
      _searchController.clear();
      setState(() => _query = '');
    }
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.history, size: 48, color: scheme.primary),
          const SizedBox(height: 12),
          Text('No questions yet', style: text.titleMedium),
          const SizedBox(height: 6),
          Text(
            'Questions you ask on the Ask tab show up here with their answers and sources.',
            textAlign: TextAlign.center,
            style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ]),
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.entry, required this.onTap});

  final HistoryEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final refused = entry.response.refused;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.fromLTRB(14, 8, 12, 8),
        leading: CircleAvatar(
          radius: 22,
          backgroundColor: refused ? scheme.surfaceContainerHighest : scheme.primaryContainer,
          foregroundColor: refused ? scheme.onSurfaceVariant : scheme.onPrimaryContainer,
          child: Icon(refused ? Icons.search_off : Icons.menu_book_outlined, size: 20),
        ),
        title: Text(
          entry.question,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(
            refused ? 'Not found in the catalog' : entry.response.answer,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        trailing: Text(
          _formatWhen(context, entry.askedAt),
          style: Theme.of(context).textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
      ),
    );
  }
}

class _HistoryDetail extends StatelessWidget {
  const _HistoryDetail({required this.entry});

  final HistoryEntry entry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Asked ${_formatWhen(context, entry.askedAt)}')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          MessageBubble(ChatMessage.user(entry.question)),
          MessageBubble(ChatMessage.assistant(entry.response)),
        ],
      ),
    );
  }
}

String _formatWhen(BuildContext context, DateTime t) {
  final now = DateTime.now();
  if (t.year == now.year && t.month == now.month && t.day == now.day) {
    return TimeOfDay.fromDateTime(t).format(context);
  }
  return MaterialLocalizations.of(context).formatShortMonthDay(t);
}
