import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Small uppercase heading above a group of cards ("RECENT", "STATUS", ...).
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text.toUpperCase(), style: AppTextStyles.of(context).sectionLabel);
  }
}
