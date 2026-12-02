import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models/chat_message.dart';
import '../theme/app_theme.dart';
import '../theme/motion.dart';
import '../widgets/app_buttons.dart';
import '../widgets/app_card.dart';
import '../widgets/exchange_view.dart';
import '../widgets/fade_slide_in.dart';
import '../widgets/pressable.dart';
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
                  _query.isEmpty
                      ? _count(entries.length)
                      : '${filtered.length} of ${_count(entries.length)}',
                  style: styles.caption,
                ),
                const SizedBox(height: AppSpacing.lg),
                _SearchField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _query = value.trim()),
                  onClear: () {
                    _searchController.clear();
                    setState(() => _query = '');
                  },
                ),
                const SizedBox(height: AppSpacing.xl),
                if (filtered.isEmpty)
                  FadeSlideIn(
                    key: ValueKey(_visits),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 44),
                      child: Center(child: Text('No matching questions', style: styles.caption)),
                    ),
                  )
                else
                  for (final (i, group) in _groupByDay(filtered).indexed)
                    // Groups come in one after another each time the tab is opened
                    FadeSlideIn(
                      key: ValueKey((_visits, group.label)),
                      delay: (Motion.of(context).fast ~/ 2) * i,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.xl),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SectionLabel(group.label),
                            const SizedBox(height: AppSpacing.sm),
                            // One card per question, with a clear gap between them
                            for (final (j, entry) in group.entries.indexed)
                              Padding(
                                padding: EdgeInsets.only(top: j == 0 ? 0 : AppSpacing.md),
                                child: AppCard(
                                  padding: EdgeInsets.zero,
                                  child: _HistoryRow(
                                    entry: entry,
                                    onTap: () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                          builder: (_) => _HistoryDetail(entry: entry)),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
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

String _count(int n) => '$n ${n == 1 ? 'question' : 'questions'}';

/// Entries (newest first) split into Today, Yesterday, Last 7 days, then one group
/// per month ("November", or "November 2025" for an earlier year).
List<({String label, List<HistoryEntry> entries})> _groupByDay(List<HistoryEntry> entries) {
  final now = DateTime.now();
  // Whole calendar days between dates (UTC, so daylight-saving changes can't shift it)
  final today = DateTime.utc(now.year, now.month, now.day);
  String labelFor(DateTime t) {
    final days = today.difference(DateTime.utc(t.year, t.month, t.day)).inDays;
    if (days <= 0) return 'Today';
    if (days == 1) return 'Yesterday';
    if (days < 7) return 'Last 7 days';
    final month = _months[t.month - 1];
    return t.year == now.year ? month : '$month ${t.year}';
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

const _months = [
  'January', 'February', 'March', 'April', 'May', 'June', //
  'July', 'August', 'September', 'October', 'November', 'December',
];

/// Search pill in the input bar's style: hairline outline that turns navy while
/// typing, and a clear button once there's text.
class _SearchField extends StatefulWidget {
  const _SearchField({required this.controller, required this.onChanged, required this.onClear});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  State<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<_SearchField> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles = AppTextStyles.of(context);
    return AnimatedContainer(
      duration: Motion.of(context).fast,
      curve: Motion.curve,
      padding: const EdgeInsets.only(left: AppSpacing.lg, right: AppSpacing.xs),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(
          color: _focus.hasFocus ? colors.accent.withValues(alpha: 0.55) : colors.cardBorder,
        ),
      ),
      child: Row(
        children: [
          Icon(Icons.search, size: 20, color: _focus.hasFocus ? colors.accent : colors.textMuted),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: TextField(
              controller: widget.controller,
              focusNode: _focus,
              onChanged: widget.onChanged,
              textInputAction: TextInputAction.search,
              cursorColor: colors.accent,
              style: styles.callout,
              decoration: InputDecoration(
                hintText: 'Search questions and answers',
                hintStyle: styles.callout.copyWith(color: colors.textMuted),
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          ValueListenableBuilder(
            valueListenable: widget.controller,
            builder: (context, value, _) => value.text.isEmpty
                ? const SizedBox(width: AppSpacing.sm)
                : AppIconButton(
                    tooltip: 'Clear search',
                    size: 36,
                    color: colors.textMuted,
                    onTap: widget.onClear,
                    icon: const Icon(Icons.cancel),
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
      padding: const EdgeInsets.only(top: 100),
      child: Column(children: [
        CircleAvatar(
          radius: 36,
          backgroundColor: colors.accent.withValues(alpha: 0.12),
          child: Icon(Icons.history, size: 34, color: colors.accent),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text('No questions yet', style: styles.headline),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Questions you ask on the Ask tab show up here with their answers and sources.',
          textAlign: TextAlign.center,
          style: styles.subhead.copyWith(color: colors.textMuted),
        ),
      ]),
    );
  }
}

/// One past question (its own card): status badge, the question, an answer preview,
/// then the number of sources and the time.
class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.entry, required this.onTap});

  final HistoryEntry entry;
  final VoidCallback onTap;

  static const _badge = 32.0;
  static const _pad = AppSpacing.lg;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles = AppTextStyles.of(context);
    final r = entry.response;
    final refused = r.refused;
    final sources = r.citations.map((c) => c.n).toSet().length;

    return Pressable(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(_pad, _pad, AppSpacing.md, _pad),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: _badge,
              height: _badge,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: refused ? colors.divider : colors.accent.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                refused ? Icons.help_outline : Icons.menu_book_outlined,
                size: 16,
                color: refused ? colors.textMuted : colors.accent,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.question,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: styles.bodyStrong.copyWith(height: 1.3),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    refused
                        ? 'Not found in the catalog'
                        // Citation markers mean nothing without the pills, so drop them
                        : r.answer.replaceAll(RegExp(r'\s*\[\d+(?:\s*,\s*\d+)*\]'), ''),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: styles.subhead.copyWith(
                      color: colors.textMuted,
                      fontStyle: refused ? FontStyle.italic : FontStyle.normal,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    [
                      if (!refused) '$sources ${sources == 1 ? 'source' : 'sources'}',
                      _formatWhen(context, entry.askedAt),
                    ].join(' · '),
                    style: styles.caption,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(Icons.chevron_right, size: 20, color: colors.textMuted),
            ),
          ],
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
