import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'app_card.dart';
import 'pressable.dart';

/// iOS Settings-style group: one card, rows separated by hairline dividers.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({super.key, required this.children, this.dividerIndent = 56});

  final List<Widget> children;

  /// Where the hairline starts; 56 lines it up with row titles after an icon.
  final double dividerIndent;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i < children.length - 1) Divider(height: 1, thickness: 0.5, indent: dividerIndent),
          ],
        ],
      ),
    );
  }
}

/// One row: icon, title (+ optional subtitle), optional value on the right, and a
/// chevron when tappable. Tappable rows press in via [Pressable].
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.title,
    this.icon,
    this.leading,
    this.subtitle,
    this.value,
    this.trailing,
    this.onTap,
  });

  final String title;
  final IconData? icon;
  final Widget? leading; // instead of [icon]
  final String? subtitle;
  final String? value;
  final Widget? trailing; // instead of the chevron
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles = AppTextStyles.of(context);
    final lead = leading ?? (icon == null ? null : Icon(icon, size: 22, color: colors.accent));

    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
      child: Row(
        children: [
          if (lead != null) ...[
            SizedBox(width: 28, child: Center(child: lead)),
            const SizedBox(width: AppSpacing.md),
          ],
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: styles.callout),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(subtitle!, style: styles.caption.copyWith(height: 1.35)),
                ],
              ],
            ),
          ),
          if (value != null) ...[
            const SizedBox(width: AppSpacing.sm),
            // Fixed share, right-aligned, so values and chevrons line up across rows
            Expanded(
              flex: 3,
              child: Text(
                value!,
                textAlign: TextAlign.end,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: styles.callout.copyWith(color: colors.textMuted),
              ),
            ),
          ],
          if (trailing != null)
            trailing!
          else if (onTap != null) ...[
            const SizedBox(width: AppSpacing.xs),
            Icon(Icons.chevron_right, size: 20, color: colors.textMuted),
          ],
        ],
      ),
    );
    return onTap == null ? row : Pressable(onTap: onTap, child: row);
  }
}
