import 'package:flutter/material.dart';

import '../app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_buttons.dart';
import '../widgets/app_card.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/section_label.dart';
import '../widgets/settings_group.dart';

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
        final colors = AppColors.of(context);
        final styles = AppTextStyles.of(context);
        final subtitle = [
          if (p.program.isNotEmpty) p.program,
          if (p.degree != null) p.degree!.label,
        ].join(' · ');

        return Scaffold(
          appBar: AppBar(
            toolbarHeight: 44,
            actions: [
              AppTextButton(label: 'Edit', onTap: () => _edit(context)),
              const SizedBox(width: AppSpacing.sm),
            ],
          ),
          body: ListView(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.page,
              0,
              AppSpacing.page,
              AppSpacing.xxl + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              Text('Profile', style: styles.pageTitle),
              const SizedBox(height: AppSpacing.lg),
              AppCard(
                onTap: () => _edit(context),
                child: Row(
                  children: [
                    const ProfileAvatar(radius: 30),
                    const SizedBox(width: AppSpacing.lg),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.name.isEmpty ? 'Graduate student' : p.name,
                            style: styles.headline,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle.isEmpty ? 'Add your details to personalize the app' : subtitle,
                            style: styles.caption,
                          ),
                          if (p.enrollment != null) ...[
                            const SizedBox(height: AppSpacing.sm),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm + 2, vertical: 3),
                              decoration: BoxDecoration(
                                color: colors.accent.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(AppRadius.pill),
                              ),
                              child: Text(
                                p.enrollment!.label,
                                style: styles.footnote.copyWith(color: colors.accent),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              const SectionLabel('Your activity'),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  _StatTile(value: entries.length, label: 'Questions\nasked'),
                  const SizedBox(width: AppSpacing.sm),
                  _StatTile(value: answered, label: 'Answered\nfrom catalog'),
                  const SizedBox(width: AppSpacing.sm),
                  _StatTile(value: sources, label: 'Catalog\nsections cited'),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              const SectionLabel('Academic details'),
              const SizedBox(height: AppSpacing.sm),
              SettingsGroup(
                children: [
                  _detail(context, Icons.badge_outlined, 'Name', p.name),
                  _detail(context, Icons.school_outlined, 'Program', p.program),
                  _detail(context, Icons.workspace_premium_outlined, 'Degree level',
                      p.degree?.label ?? ''),
                  _detail(context, Icons.event_note_outlined, 'Enrollment',
                      p.enrollment?.label ?? ''),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Text(
                  'Your profile stays on this device and is not sent with your questions. '
                  'It resets when you close the app.',
                  style: styles.caption.copyWith(height: 1.4),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _detail(BuildContext context, IconData icon, String label, String value) => SettingsRow(
        icon: icon,
        title: label,
        value: value.isEmpty ? 'Not set' : value,
        onTap: () => _edit(context),
      );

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
    final styles = AppTextStyles.of(context);
    return Expanded(
      child: AppCard(
        padding: const EdgeInsets.all(AppSpacing.md + 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$value', style: styles.stat.copyWith(color: AppColors.of(context).accent)),
            const SizedBox(height: AppSpacing.xs),
            Text(label,
                style: styles.footnote.copyWith(
                  fontWeight: FontWeight.w400,
                  height: 1.3,
                  color: AppColors.of(context).textMuted,
                )),
          ],
        ),
      ),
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
    final colors = AppColors.of(context);
    final field = InputDecoration(
      filled: true,
      fillColor: colors.surface,
      hintStyle: AppTextStyles.of(context).callout.copyWith(color: colors.textMuted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.small),
        borderSide: BorderSide.none,
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit profile'),
        actions: [
          AppTextButton(label: 'Save', onTap: _save),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.page, AppSpacing.sm, AppSpacing.page, AppSpacing.xxl),
        children: [
          const SectionLabel('Name'),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            style: AppTextStyles.of(context).callout,
            decoration: field.copyWith(hintText: 'Your name'),
          ),
          const SizedBox(height: AppSpacing.xl),
          const SectionLabel('Program'),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _program,
            textCapitalization: TextCapitalization.words,
            style: AppTextStyles.of(context).callout,
            decoration: field.copyWith(hintText: 'e.g. MS Computer Science'),
          ),
          const SizedBox(height: AppSpacing.xl),
          const SectionLabel('Degree level'),
          const SizedBox(height: AppSpacing.sm),
          AppSegmented<DegreeLevel>(
            segments: {
              for (final d in DegreeLevel.values)
                d: d == DegreeLevel.certificate ? 'Certificate' : d.label,
            },
            selected: _degree,
            onChanged: (d) => setState(() => _degree = d),
          ),
          const SizedBox(height: AppSpacing.xl),
          const SectionLabel('Enrollment'),
          const SizedBox(height: AppSpacing.sm),
          AppSegmented<Enrollment>(
            segments: {for (final e in Enrollment.values) e: e.label},
            selected: _enrollment,
            onChanged: (e) => setState(() => _enrollment = e),
          ),
          const SizedBox(height: AppSpacing.xxl),
          AppFilledButton(label: 'Save', onTap: _save),
        ],
      ),
    );
  }
}
