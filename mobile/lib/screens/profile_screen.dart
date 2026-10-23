import 'package:flutter/material.dart';

import '../app_state.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/section_label.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([profile, chatHistory]),
      builder: (context, _) {
        final p = profile.value;
        final entries = chatHistory.entries;
        final answered = entries.where((e) => !e.response.refused).length;
        final sources = {
          for (final e in entries)
            for (final c in e.response.citations) c.section,
        }.length;
        final scheme = Theme.of(context).colorScheme;
        final subtitle = [
          if (p.program.isNotEmpty) p.program,
          if (p.degree != null) p.degree!.label,
        ].join(' · ');

        return Scaffold(
          appBar: AppBar(
            title: const Text('Profile', style: TextStyle(fontWeight: FontWeight.w700)),
            actions: [
              TextButton(onPressed: () => _edit(context), child: const Text('Edit')),
            ],
          ),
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
                child: Row(
                  children: [
                    const ProfileAvatar(
                      radius: 32,
                      background: Color(0x33FFFFFF),
                      foreground: Colors.white,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.name.isEmpty ? 'Graduate student' : p.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            subtitle.isEmpty ? 'Add your details to personalize the app' : subtitle,
                            style: const TextStyle(color: Color(0xFFDDE6F3), height: 1.3),
                          ),
                          if (p.enrollment != null) ...[
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0x33FFFFFF),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                p.enrollment!.label,
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const SectionLabel('Your activity'),
              const SizedBox(height: 10),
              Row(
                children: [
                  _StatTile(value: entries.length, label: 'Questions\nasked'),
                  const SizedBox(width: 10),
                  _StatTile(value: answered, label: 'Answered\nfrom catalog'),
                  const SizedBox(width: 10),
                  _StatTile(value: sources, label: 'Catalog\nsections cited'),
                ],
              ),
              const SizedBox(height: 24),
              const SectionLabel('Academic details'),
              const SizedBox(height: 10),
              Card(
                child: Column(
                  children: [
                    _DetailTile(icon: Icons.badge_outlined, label: 'Name', value: p.name,
                        onTap: () => _edit(context)),
                    const Divider(height: 1, indent: 56, endIndent: 16),
                    _DetailTile(icon: Icons.school_outlined, label: 'Program', value: p.program,
                        onTap: () => _edit(context)),
                    const Divider(height: 1, indent: 56, endIndent: 16),
                    _DetailTile(icon: Icons.workspace_premium_outlined, label: 'Degree level',
                        value: p.degree?.label ?? '', onTap: () => _edit(context)),
                    const Divider(height: 1, indent: 56, endIndent: 16),
                    _DetailTile(icon: Icons.event_note_outlined, label: 'Enrollment',
                        value: p.enrollment?.label ?? '', onTap: () => _edit(context)),
                  ],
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
                    Icon(Icons.lock_outline, size: 18, color: scheme.onSurfaceVariant),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Your profile stays on this device and is not sent with your questions. '
                        'It resets when you close the app.',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(height: 1.4, color: scheme.onSurfaceVariant),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _edit(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const _EditProfileScreen()));
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$value',
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w700, color: scheme.primary)),
              const SizedBox(height: 4),
              Text(label,
                  style: Theme.of(context)
                      .textTheme
                      .labelSmall
                      ?.copyWith(color: scheme.onSurfaceVariant, height: 1.3)),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailTile extends StatelessWidget {
  const _DetailTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      subtitle: Text(
        value.isEmpty ? 'Not set' : value,
        style: value.isEmpty ? TextStyle(color: scheme.onSurfaceVariant.withValues(alpha: 0.7)) : null,
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}

class _EditProfileScreen extends StatefulWidget {
  const _EditProfileScreen();

  @override
  State<_EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<_EditProfileScreen> {
  late final _name = TextEditingController(text: profile.value.name);
  late final _program = TextEditingController(text: profile.value.program);
  late DegreeLevel? _degree = profile.value.degree;
  late Enrollment? _enrollment = profile.value.enrollment;

  @override
  void dispose() {
    _name.dispose();
    _program.dispose();
    super.dispose();
  }

  void _save() {
    profile.value = StudentProfile(
      name: _name.text.trim(),
      program: _program.text.trim(),
      degree: _degree,
      enrollment: _enrollment,
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final field = InputDecoration(
      filled: true,
      fillColor: scheme.surfaceContainerLowest,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit profile'),
        actions: [TextButton(onPressed: _save, child: const Text('Save'))],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          const SectionLabel('Name'),
          const SizedBox(height: 8),
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: field.copyWith(hintText: 'Your name'),
          ),
          const SizedBox(height: 20),
          const SectionLabel('Program'),
          const SizedBox(height: 8),
          TextField(
            controller: _program,
            textCapitalization: TextCapitalization.words,
            decoration: field.copyWith(hintText: 'e.g. MS Computer Science'),
          ),
          const SizedBox(height: 20),
          const SectionLabel('Degree level'),
          const SizedBox(height: 8),
          SegmentedButton<DegreeLevel>(
            emptySelectionAllowed: true,
            showSelectedIcon: false,
            segments: [
              for (final d in DegreeLevel.values)
                ButtonSegment(
                  value: d,
                  label: Text(d == DegreeLevel.certificate ? 'Certificate' : d.label),
                ),
            ],
            selected: {?_degree},
            onSelectionChanged: (s) => setState(() => _degree = s.firstOrNull),
          ),
          const SizedBox(height: 20),
          const SectionLabel('Enrollment'),
          const SizedBox(height: 8),
          SegmentedButton<Enrollment>(
            emptySelectionAllowed: true,
            showSelectedIcon: false,
            segments: [
              for (final e in Enrollment.values) ButtonSegment(value: e, label: Text(e.label)),
            ],
            selected: {?_enrollment},
            onSelectionChanged: (s) => setState(() => _enrollment = s.firstOrNull),
          ),
          const SizedBox(height: 32),
          FilledButton(onPressed: _save, child: const Text('Save')),
        ],
      ),
    );
  }
}
