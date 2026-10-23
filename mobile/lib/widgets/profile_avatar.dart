import 'package:flutter/material.dart';

import '../app_state.dart';
import '../theme/app_theme.dart';

/// The student's initials in a circle, or a person icon when no name is set.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({super.key, this.radius = 18, this.background, this.foreground});

  final double radius;
  final Color? background;
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final fg = foreground ?? colors.accent;
    return ValueListenableBuilder(
      valueListenable: profile,
      builder: (context, p, _) => CircleAvatar(
        radius: radius,
        backgroundColor: background ?? colors.accent.withValues(alpha: 0.14),
        foregroundColor: fg,
        child: p.initials.isEmpty
            ? Icon(Icons.person_outline, size: radius * 1.1, color: fg)
            // Initials scale with the avatar, so the size is derived rather than a type token
            : Text(p.initials,
                style: AppTextStyles.of(context)
                    .micro
                    .copyWith(fontSize: radius * 0.8, color: fg)),
      ),
    );
  }
}
