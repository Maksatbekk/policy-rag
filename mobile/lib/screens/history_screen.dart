import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models/chat_message.dart';
import '../theme/app_theme.dart';
import '../widgets/app_buttons.dart';
import '../widgets/app_card.dart';
import '../widgets/exchange_view.dart';
import '../widgets/fade_slide_in.dart';
import '../widgets/section_label.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  // Bumped each time the tab becomes visible so the list plays its entrance again
  int _visits = 0;
  bool _visible = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // AppShell keeps every tab mounted and only enables tickers on the visible one
    final visible = TickerMode.valuesOf(context).enabled;
    if (visible && !_visible) _visits++;
    _visible = visible;
  }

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
        final styles = AppTextStyles.of(context);

        return Scaffold(
          appBar: AppBar(
            toolbarHeight: 44,
            actions: [
              if (entries.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: AppIconButton(
                    tooltip: 'Clear history',
                    onTap: () => _confirmClear(context),
                    icon: const Icon(Icons.delete_outline),
                  ),
                ),
            ],
          ),
          body: ListView(
            // Bottom inset clears the floating tab bar
            padding: EdgeInsets.fromLTRB(
              AppSpacing.page,
              0,
              AppSpacing.page,
              AppSpacing.xxl + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              Text('History', style: styles.pageTitle),
              if (entries.isEmpty)
                const _EmptyHistory()
              else ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${filtered.length} ${filtered.length == 1 ? 'question' : 'questions'}',
                  style: styles.caption,
                ),
                const SizedBox(height: AppSpacing.lg),
                _SearchField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _query = value.trim()),
                ),
                const SizedBox(height: AppSpacing.xl),
                FadeSlideIn(
                  key: ValueKey(_visits),
                  child: filtered.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.symmetric(vertical: 44),
                          child: Center(
                            child: Text('No matching questions', style: styles.caption),
                          ),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final group in _groupByDay(filtered)) ...[
                              SectionLabel(group.label),
                              const SizedBox(height: AppSpacing.sm),
                              for (final entry in group.entries)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                                  child: _HistoryRow(
                                    entry: entry,
                                    onTap: () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                          builder: (_) => _HistoryDetail(entry: entry)),
                                    ),
                                  ),
                                ),
                              const SizedBox(height: AppSpacing.lg),
                            ],
                          ],
                        ),
                ),
                Text(
                  auth.isSignedIn
                      ? 'History is saved to your account.'
                      : 'History is kept on this device until you close the app.',
                  textAlign: TextAlign.center,
                  style: styles.caption,
                ),
              ],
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
          AppTextButton(label: 'Cancel', onTap: () => Navigator.pop(context, false)),
          AppTextButton(
            label: 'Clear',
            color: AppColors.of(context).danger,
            onTap: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );
    if (ok == true) {
      chatHistory.clear();
      auth.clearSavedHistory(); // signed in: also delete it on the server
      _searchController.clear();
      setState(() => _query = '');
    }
  }
}

/// Entries (newest first) split into Today / Yesterday / Earlier.
List<({String label, List<HistoryEntry> entries})> _groupByDay(List<HistoryEntry> entries) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final yesterday = today.subtract(const Duration(days: 1));
  String labelFor(DateTime t) {
    final day = DateTime(t.year, t.month, t.day);
    if (day == today) return 'Today';
    if (day == yesterday) return 'Yesterday';
    return 'Earlier';
  }

  final groups = <({String label, List<HistoryEntry> entries})>[];
  for (final e in entries) {
    final label = labelFor(e.askedAt);
    if (groups.isEmpty || groups.last.label != label) {
      groups.add((label: label, entries: <HistoryEntry>[]));
    }
    groups.last.entries.add(e);
  }
  return groups;
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        children: [
          Icon(Icons.search, size: 20, color: colors.textMuted),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              textInputAction: TextInputAction.search,
              style: AppTextStyles.of(context).callout,
              decoration: InputDecoration(
                hintText: 'Search questions and answers',
                hintStyle: AppTextStyles.of(context).callout.copyWith(color: colors.textMuted),
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles = AppTextStyles.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 120),
      child: Column(children: [
        Icon(Icons.history, size: 40, color: colors.textMuted),
        const SizedBox(height: AppSpacing.md),
        Text('No questions yet', style: styles.title),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Questions you ask on the Ask tab show up here with their answers and sources.',
          textAlign: TextAlign.center,
          style: styles.caption,
        ),
      ]),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.entry, required this.onTap});

  final HistoryEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles = AppTextStyles.of(context);
    final refused = entry.response.refused;
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  entry.question,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: styles.bodyStrong,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(_formatWhen(context, entry.askedAt), style: styles.caption),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            refused
                ? 'Not found in the catalog'
                // Citation markers mean nothing without the pills, so drop them from the preview
                : entry.response.answer.replaceAll(RegExp(r'\s*\[\d+(?:\s*,\s*\d+)*\]'), ''),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: styles.subhead.copyWith(
              color: colors.textMuted,
              fontStyle: refused ? FontStyle.italic : FontStyle.normal,
            ),
          ),
        ],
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
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          ExchangeView(ChatMessage.user(entry.question)),
          ExchangeView(ChatMessage.assistant(entry.response)),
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
