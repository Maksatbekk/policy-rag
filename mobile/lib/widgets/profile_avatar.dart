import 'package:flutter/material.dart';

import '../app_state.dart';

/// The student's initials in a circle, or a person icon when no name is set.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({super.key, this.radius = 18, this.background, this.foreground});

  final double radius;
  final Color? background;
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = foreground ?? scheme.onPrimaryContainer;
    return ValueListenableBuilder(
      valueListenable: profile,
      builder: (context, p, _) => CircleAvatar(
        radius: radius,
        backgroundColor: background ?? scheme.primaryContainer,
        foregroundColor: fg,
        child: p.initials.isEmpty
            ? Icon(Icons.person_outline, size: radius * 1.1, color: fg)
            : Text(p.initials,
                style: TextStyle(fontSize: radius * 0.8, fontWeight: FontWeight.w700, color: fg)),
      ),
    );
  }
}
