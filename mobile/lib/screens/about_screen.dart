import 'package:flutter/material.dart';

import '../app_state.dart';
import '../services/api_client.dart';
import '../widgets/section_label.dart';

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
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('About', style: TextStyle(fontWeight: FontWeight.w700))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                colors: [Color(0xFF1F3A68), Color(0xFF345681)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: Color(0x33FFFFFF),
                  child: Icon(Icons.school_outlined, color: Colors.white, size: 28),
                ),
                SizedBox(height: 20),
                Text(
                  'NAU Graduate\nPolicy Assistant',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Answers from the NAU Academic Catalog 2026–27, with sources.',
                  style: TextStyle(color: Color(0xFFDDE6F3), height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const SectionLabel('Status'),
          const SizedBox(height: 10),
          Card(
            child: ListTile(
              leading: _StatusDot(ok: _serverOk),
              title: Text(switch (_serverOk) {
                null => 'Checking server…',
                true => 'Server connected',
                false => "Can't reach server",
              }),
              subtitle: Text(_api.baseUrl),
              trailing: IconButton(
                tooltip: 'Check again',
                onPressed: _serverOk == null ? null : _checkServer,
                icon: const Icon(Icons.refresh),
              ),
            ),
          ),
          const SizedBox(height: 24),
          const SectionLabel('How answers work'),
          const SizedBox(height: 10),
          const Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.manage_search),
                  title: Text('Searches the catalog'),
                  subtitle: Text('Your question is matched against passages from the official catalog.'),
                ),
                Divider(height: 1, indent: 56, endIndent: 16),
                ListTile(
                  leading: Icon(Icons.format_quote_outlined),
                  title: Text('Cites its sources'),
                  subtitle: Text('Every answer lists its [n] sources. Tap one to see the section and page.'),
                ),
                Divider(height: 1, indent: 56, endIndent: 16),
                ListTile(
                  leading: Icon(Icons.search_off),
                  title: Text("Says when it can't find it"),
                  subtitle: Text("If the catalog doesn't cover your question, it tells you instead of guessing."),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const SectionLabel('Appearance'),
          const SizedBox(height: 10),
          Card(
            child: ValueListenableBuilder(
              valueListenable: themeMode,
              builder: (context, mode, _) => ListTile(
                leading: const Icon(Icons.palette_outlined),
                title: const Text('Theme'),
                subtitle: Text(_themeLabel(mode)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _chooseTheme(context, mode),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, size: 18, color: scheme.onSurfaceVariant),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Not official advice. Confirm important decisions with the Graduate College '
                    'or your academic advisor.',
                    style: text.bodySmall?.copyWith(height: 1.4, color: scheme.onSurfaceVariant),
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
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final mode in ThemeMode.values)
              ListTile(
                title: Text(_themeLabel(mode)),
                trailing: mode == current ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(context, mode),
              ),
          ],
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
    return Icon(
      ok! ? Icons.check_circle : Icons.error,
      color: ok! ? const Color(0xFF2E7D32) : Theme.of(context).colorScheme.error,
    );
  }
}
