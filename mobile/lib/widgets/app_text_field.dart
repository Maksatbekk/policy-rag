import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Filled, borderless text field in the app's style, with an optional error line
/// under it.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.controller,
    this.hint,
    this.error,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.autofillHints,
    this.obscureText = false,
    this.autocorrect = true,
    this.suffix,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String? hint;
  final String? error;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final Iterable<String>? autofillHints;
  final bool obscureText;
  final bool autocorrect;
  final Widget? suffix;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles = AppTextStyles.of(context);
    OutlineInputBorder border(Color? color) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.small),
          borderSide: color == null ? BorderSide.none : BorderSide(color: color),
        );

    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      textCapitalization: textCapitalization,
      autofillHints: autofillHints,
      obscureText: obscureText,
      autocorrect: autocorrect && !obscureText,
      enableSuggestions: !obscureText,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      style: styles.callout,
      decoration: InputDecoration(
        filled: true,
        fillColor: colors.surface,
        hintText: hint,
        hintStyle: styles.callout.copyWith(color: colors.textMuted),
        errorText: error,
        errorStyle: styles.caption.copyWith(color: colors.danger),
        suffixIcon: suffix,
        border: border(null),
        enabledBorder: border(null),
        focusedBorder: border(null),
        errorBorder: border(colors.danger),
        focusedErrorBorder: border(colors.danger),
      ),
    );
  }
}
