import 'package:flutter/material.dart';

import '../app_state.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';
import '../widgets/app_buttons.dart';
import '../widgets/app_card.dart';
import '../widgets/section_label.dart';
import '../widgets/settings_group.dart';

class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  final _api = ApiClient();
  bool? _serverOk; // null while checking

  @override
  void initState() {
    super.initState();
    _checkServer();
  }

  Future<void> _checkServer() async {
    setState(() => _serverOk = null);
    final ok = await _api.health();
    if (mounted) setState(() => _serverOk = ok);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles = AppTextStyles.of(context);

    return Scaffold(
      appBar: AppBar(toolbarHeight: 44),
      body: ListView(
        // Bottom inset clears the floating tab bar
        padding: EdgeInsets.fromLTRB(
          AppSpacing.page,
          0,
          AppSpacing.page,
          AppSpacing.xxl + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          Text('About', style: styles.pageTitle),
          const SizedBox(height: AppSpacing.lg),
          AppCard(
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: colors.accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppRadius.small),
                  ),
                  child: Icon(Icons.school_outlined, color: colors.accent),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('NAU Graduate Policy Assistant', style: styles.title),
                      const SizedBox(height: 2),
                      Text('Answers from the NAU Academic Catalog 2026–27, with sources.',
                          style: styles.caption),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          const SectionLabel('Status'),
          const SizedBox(height: AppSpacing.sm),
          SettingsGroup(
            children: [
              SettingsRow(
                leading: _StatusDot(ok: _serverOk),
                title: switch (_serverOk) {
                  null => 'Checking server…',
                  true => 'Server connected',
                  false => "Can't reach server",
                },
                subtitle: _api.baseUrl,
                trailing: AppIconButton(
                  tooltip: 'Check again',
                  size: 36,
                  color: colors.accent,
                  onTap: _serverOk == null ? null : _checkServer,
                  icon: const Icon(Icons.refresh),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          const SectionLabel('How answers work'),
          const SizedBox(height: AppSpacing.sm),
          const SettingsGroup(
            children: [
              SettingsRow(
                icon: Icons.manage_search,
                title: 'Searches the catalog',
                subtitle: 'Your question is matched against passages from the official catalog.',
              ),
              SettingsRow(
                icon: Icons.format_quote_outlined,
                title: 'Cites its sources',
                subtitle: 'Every answer lists its [n] sources. Tap one to see the section and page.',
              ),
              SettingsRow(
                icon: Icons.search_off,
                title: "Says when it can't find it",
                subtitle: "If the catalog doesn't cover your question, it tells you instead of guessing.",
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          const SectionLabel('Appearance'),
          const SizedBox(height: AppSpacing.sm),
          ValueListenableBuilder(
            valueListenable: themeMode,
            builder: (context, mode, _) => SettingsGroup(
              children: [
                SettingsRow(
                  icon: Icons.palette_outlined,
                  title: 'Theme',
                  value: _themeLabel(mode),
                  onTap: () => _chooseTheme(context, mode),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Text(
              'Not official advice. Confirm important decisions with the Graduate College '
              'or your academic advisor.',
              style: styles.caption.copyWith(height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  static String _themeLabel(ThemeMode mode) => switch (mode) {
        ThemeMode.system => 'System',
        ThemeMode.light => 'Light',
        ThemeMode.dark => 'Dark',
      };

  Future<void> _chooseTheme(BuildContext context, ThemeMode current) async {
    final picked = await showModalBottomSheet<ThemeMode>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, AppSpacing.lg),
          child: SettingsGroup(
            dividerIndent: AppSpacing.lg,
            children: [
              for (final mode in ThemeMode.values)
                SettingsRow(
                  title: _themeLabel(mode),
                  // A check marks the current mode; an empty box keeps rows the same height
                  trailing: mode == current
                      ? Icon(Icons.check, size: 20, color: AppColors.of(context).accent)
                      : const SizedBox(width: 20, height: 20),
                  onTap: () => Navigator.pop(context, mode),
                ),
            ],
          ),
        ),
      ),
    );
    if (picked != null) themeMode.value = picked;
  }
}

class _StatusDot extends StatelessWidget {
  const _StatusDot({required this.ok});

  final bool? ok;

  @override
  Widget build(BuildContext context) {
    if (ok == null) {
      return const SizedBox(
          width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2));
    }
    final colors = AppColors.of(context);
    return Icon(
      ok! ? Icons.check_circle : Icons.error,
      size: 22,
      color: ok! ? colors.accent : colors.danger,
    );
  }
}
