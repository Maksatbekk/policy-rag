import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/motion.dart';
import 'pressable.dart';

/// Round icon button (44px target). [filled] makes it an accent circle, like Send.
class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    this.onTap,
    this.filled = false,
    this.color,
    this.size = 44,
  });

  final Widget icon;
  final String tooltip;
  final VoidCallback? onTap; // null = disabled
  final bool filled;
  final Color? color; // icon color when not filled (defaults to text)
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final enabled = onTap != null;
    final iconColor = filled
        ? (enabled ? colors.background : colors.textMuted)
        : (enabled ? (color ?? colors.text) : colors.textMuted);

    return Tooltip(
      message: tooltip,
      excludeFromSemantics: true,
      child: Semantics(
        label: tooltip,
        child: Pressable(
          onTap: onTap,
          child: AnimatedContainer(
            duration: Motion.of(context).fast,
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: filled
                ? BoxDecoration(
                    color: enabled ? colors.accent : colors.divider,
                    shape: BoxShape.circle,
                  )
                : null,
            child: IconTheme.merge(
              data: IconThemeData(size: 22, color: iconColor),
              child: icon,
            ),
          ),
        ),
      ),
    );
  }
}

/// Text-only button in the accent color (or [color]), with an optional leading icon.
class AppTextButton extends StatelessWidget {
  const AppTextButton({
    super.key,
    required this.label,
    this.onTap,
    this.icon,
    this.color,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final Color? color;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final fg = onTap == null ? colors.textMuted : (color ?? colors.accent);
    return Pressable(
      onTap: onTap,
      child: Padding(
        padding: padding,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 18, color: fg),
              const SizedBox(width: AppSpacing.xs + 2),
            ],
            Text(label,
                style: AppTextStyles.of(context).callout.copyWith(
                      color: fg,
                      fontWeight: FontWeight.w600,
                    )),
          ],
        ),
      ),
    );
  }
}

/// Full-width accent capsule button for the main action of a form.
class AppFilledButton extends StatelessWidget {
  const AppFilledButton({super.key, required this.label, this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final enabled = onTap != null;
    return Pressable(
      onTap: onTap,
      child: Container(
        height: 50,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: enabled ? colors.accent : colors.divider,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Text(label,
            style: AppTextStyles.of(context).bodyStrong.copyWith(
                  color: enabled ? colors.background : colors.textMuted,
                )),
      ),
    );
  }
}

/// iOS-style segmented control. Tapping the selected segment clears it.
class AppSegmented<T> extends StatelessWidget {
  const AppSegmented({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
  });

  final Map<T, String> segments; // value -> label
  final T? selected;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles = AppTextStyles.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    // The selected thumb sits a step "above" the track: white in light, lighter grey in dark
    final thumb = dark ? colors.divider : colors.background;

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: Row(
        children: [
          for (final entry in segments.entries)
            Expanded(
              child: Semantics(
                selected: entry.key == selected,
                child: Pressable(
                  onTap: () => onChanged(entry.key == selected ? null : entry.key),
                  child: AnimatedContainer(
                    duration: Motion.of(context).fast,
                    curve: Motion.curve,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: entry.key == selected ? thumb : colors.surface.withValues(alpha: 0),
                      borderRadius: BorderRadius.circular(AppRadius.small - 3),
                    ),
                    child: Text(
                      entry.value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: styles.subhead.copyWith(
                        fontWeight: entry.key == selected ? FontWeight.w600 : FontWeight.w400,
                        color: entry.key == selected ? colors.text : colors.textMuted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
