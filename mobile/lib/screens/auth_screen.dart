import 'package:flutter/material.dart';

import '../app_state.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_buttons.dart';
import '../widgets/app_text_field.dart';
import '../widgets/section_label.dart';

enum AuthMode { register, logIn }

/// Create account / log in form. Pops back to the caller once signed in.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.mode});

  final AuthMode mode;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  bool _showPassword = false;
  bool _busy = false;
  // Inline errors appear after the first submit, then update as the user types
  bool _submitted = false;
  String? _formError;

  bool get _register => widget.mode == AuthMode.register;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  String? get _nameError => _submitted && _register ? AuthService.checkName(_name.text) : null;
  String? get _emailError => _submitted ? AuthService.checkEmail(_email.text) : null;
  String? get _passwordError =>
      _submitted ? AuthService.checkPassword(_password.text, isNew: _register) : null;

  Future<void> _submit() async {
    if (_busy) return;
    setState(() {
      _submitted = true;
      _formError = null;
    });
    if (_nameError != null || _emailError != null || _passwordError != null) return;

    setState(() => _busy = true);
    try {
      if (_register) {
        await auth.register(name: _name.text, email: _email.text, password: _password.text);
      } else {
        await auth.logIn(email: _email.text, password: _password.text);
      }
      if (mounted) Navigator.pop(context);
    } on AuthException catch (e) {
      if (mounted) setState(() => _formError = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _switchMode() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute<void>(
        builder: (_) => AuthScreen(mode: _register ? AuthMode.logIn : AuthMode.register),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles = AppTextStyles.of(context);
    void edited(String _) {
      if (_submitted || _formError != null) setState(() => _formError = null);
    }

    return Scaffold(
      appBar: AppBar(toolbarHeight: 44),
      body: AutofillGroup(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.page,
            0,
            AppSpacing.page,
            AppSpacing.xxl + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            Text(_register ? 'Create account' : 'Log in', style: styles.pageTitle),
            const SizedBox(height: AppSpacing.sm),
            Text(
              _register
                  ? 'Keep your program, degree level and enrollment on your profile.'
                  : 'Welcome back. Log in to see your profile.',
              style: styles.caption.copyWith(height: 1.4),
            ),
            const SizedBox(height: AppSpacing.xl),
            if (_register) ...[
              const SectionLabel('Name'),
              const SizedBox(height: AppSpacing.sm),
              AppTextField(
                controller: _name,
                hint: 'Your full name',
                error: _nameError,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
                onChanged: edited,
              ),
              const SizedBox(height: AppSpacing.xl),
            ],
            const SectionLabel('Email'),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              controller: _email,
              hint: 'you@na.edu',
              error: _emailError,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autocorrect: false,
              autofillHints: const [AutofillHints.email],
              onChanged: edited,
            ),
            const SizedBox(height: AppSpacing.xl),
            const SectionLabel('Password'),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              controller: _password,
              hint: _register
                  ? 'At least ${AuthService.minPasswordLength} characters'
                  : 'Your password',
              error: _passwordError,
              obscureText: !_showPassword,
              textInputAction: TextInputAction.done,
              autofillHints: [_register ? AutofillHints.newPassword : AutofillHints.password],
              onChanged: edited,
              onSubmitted: (_) => _submit(),
              suffix: AppIconButton(
                tooltip: _showPassword ? 'Hide password' : 'Show password',
                color: colors.textMuted,
                onTap: () => setState(() => _showPassword = !_showPassword),
                icon: Icon(_showPassword
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined),
              ),
            ),
            if (_formError != null) ...[
              const SizedBox(height: AppSpacing.lg),
              Semantics(
                liveRegion: true,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.error_outline, size: 18, color: colors.danger),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(_formError!,
                          style: styles.subhead.copyWith(color: colors.danger)),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.xxl),
            AppFilledButton(
              label: _busy
                  ? (_register ? 'Creating account…' : 'Logging in…')
                  : (_register ? 'Create account' : 'Log in'),
              onTap: _busy ? null : _submit,
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _register ? 'Already have an account?' : 'New here?',
                  style: styles.subhead.copyWith(color: colors.textMuted),
                ),
                AppTextButton(
                  label: _register ? 'Log in' : 'Create account',
                  onTap: _switchMode,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
