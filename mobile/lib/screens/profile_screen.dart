import 'package:flutter/material.dart';

import '../app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_buttons.dart';
import '../widgets/app_card.dart';
import '../widgets/app_text_field.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/section_label.dart';
import '../widgets/settings_group.dart';
import 'auth_screen.dart';

/// The account page: the profile when signed in, otherwise an invitation to
/// create an account or log in.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([auth, profile, chatHistory]),
      builder: (context, _) {
        final account = auth.currentUser;
        if (account == null) return const _SignedOutView();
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
                            subtitle.isEmpty ? 'Add your program and degree' : subtitle,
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
              const SizedBox(height: AppSpacing.xl),
              const SectionLabel('Account'),
              const SizedBox(height: AppSpacing.sm),
              SettingsGroup(
                children: [
                  SettingsRow(icon: Icons.mail_outline, title: 'Email', value: account.email),
                  SettingsRow(
                    leading: Icon(Icons.logout, color: colors.danger),
                    title: 'Log out',
                    trailing: const SizedBox.shrink(),
                    onTap: () => _confirmLogOut(context),
                  ),
                ],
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

  Future<void> _confirmLogOut(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('Your profile is cleared from the app until you log in again. '
            'Your question history is saved to your account.'),
        actions: [
          AppTextButton(label: 'Cancel', onTap: () => Navigator.pop(context, false)),
          AppTextButton(
            label: 'Log out',
            color: AppColors.of(context).danger,
            onTap: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );
    if (confirmed == true) auth.logOut();
  }

  void _edit(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const _EditProfileScreen()));
  }
}

class _SignedOutView extends StatelessWidget {
  const _SignedOutView();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles = AppTextStyles.of(context);

    void open(AuthMode mode) => Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => AuthScreen(mode: mode)));

    return Scaffold(
      appBar: AppBar(toolbarHeight: 44),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.lg,
          AppSpacing.page,
          AppSpacing.xxl + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          Center(
            child: CircleAvatar(
              radius: 44,
              backgroundColor: colors.accent.withValues(alpha: 0.14),
              child: Icon(Icons.person_outline, size: 48, color: colors.accent),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text('Your account', textAlign: TextAlign.center, style: styles.pageTitle),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Create an account or log in to keep a profile in the app.',
            textAlign: TextAlign.center,
            style: styles.subhead.copyWith(color: colors.textMuted),
          ),
          const SizedBox(height: AppSpacing.xl),
          const SettingsGroup(
            children: [
              SettingsRow(
                icon: Icons.school_outlined,
                title: 'Your academic details',
                subtitle: 'Program, degree level and enrollment in one place',
              ),
              SettingsRow(
                icon: Icons.insights_outlined,
                title: 'Your activity',
                subtitle: 'Questions asked and catalog sections cited',
              ),
              SettingsRow(
                icon: Icons.chat_bubble_outline,
                title: 'No account needed to ask',
                subtitle: 'Questions and History work either way',
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxl),
          AppFilledButton(label: 'Create account', onTap: () => open(AuthMode.register)),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Already have an account?',
                  style: styles.subhead.copyWith(color: colors.textMuted)),
              AppTextButton(label: 'Log in', onTap: () => open(AuthMode.logIn)),
            ],
          ),
        ],
      ),
    );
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
          AppTextField(
            controller: _name,
            hint: 'Your name',
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: AppSpacing.xl),
          const SectionLabel('Program'),
          const SizedBox(height: AppSpacing.sm),
          AppTextField(
            controller: _program,
            hint: 'e.g. MS Computer Science',
            textCapitalization: TextCapitalization.words,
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
