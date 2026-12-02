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
          const _Banner(),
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
          const AppCard(
            child: Column(
              children: [
                _Step(
                  n: 1,
                  title: 'Searches the catalog',
                  text: 'Your question is matched against passages from the official catalog.',
                ),
                _Step(
                  n: 2,
                  title: 'Cites its sources',
                  text: 'Every answer lists its [n] sources. Tap one to see the section and page.',
                ),
                _Step(
                  n: 3,
                  title: "Says when it can't find it",
                  text: "If the catalog doesn't cover your question, it tells you instead of guessing.",
                  last: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          // Theme is a quiet row next to Licenses; tapping it opens a small chooser
          SettingsGroup(
            children: [
              ValueListenableBuilder(
                valueListenable: themeMode,
                builder: (context, mode, _) => SettingsRow(
                  icon: Icons.palette_outlined,
                  title: 'Theme',
                  value: _themeLabel(mode),
                  onTap: () => _chooseTheme(context, mode),
                ),
              ),
              SettingsRow(
                icon: Icons.description_outlined,
                title: 'Licenses',
                subtitle: 'Open-source software and fonts used in the app',
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: 'NAU Graduate Policy Assistant',
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          AppCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, size: 20, color: colors.textMuted),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    'Not official advice. Confirm important decisions with the Graduate College '
                    'or your academic advisor.',
                    style: styles.subhead.copyWith(color: colors.textMuted),
                  ),
                ),
              ],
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

/// Navy banner with the university shield, matching the launch splash.
class _Banner extends StatelessWidget {
  const _Banner();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles = AppTextStyles.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: colors.brand,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Row(
        children: [
          Image.asset('assets/branding/shield.png', width: 52, semanticLabel: 'University shield'),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('NAU Graduate Policy Assistant',
                    style: styles.title.copyWith(color: colors.onBrand)),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'North American University · Academic Catalog 2026–27',
                  style: styles.caption.copyWith(color: colors.onBrand.withValues(alpha: 0.75)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One numbered step, joined to the next by a thin line.
class _Step extends StatelessWidget {
  const _Step({required this.n, required this.title, required this.text, this.last = false});

  final int n;
  final String title;
  final String text;
  final bool last;

  static const _dot = 26.0;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles = AppTextStyles.of(context);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: _dot,
                height: _dot,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: colors.accent, shape: BoxShape.circle),
                child: Text('$n', style: styles.micro.copyWith(color: colors.background)),
              ),
              if (!last)
                Expanded(
                  child: Container(
                    width: 1.5,
                    margin: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                    color: colors.divider,
                  ),
                ),
            ],
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: 3, bottom: last ? 0 : AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: styles.bodyStrong),
                  const SizedBox(height: AppSpacing.xs),
                  Text(text, style: styles.subhead.copyWith(color: colors.textMuted)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
