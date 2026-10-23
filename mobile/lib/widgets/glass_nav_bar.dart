import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';
import '../theme/motion.dart';
import 'pressable.dart';

class GlassNavItem {
  const GlassNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

/// Floating, icon-only "liquid glass" capsule tab bar, centered above the home
/// indicator. Use with Scaffold(extendBody: true) so page content scrolls behind it;
/// the Scaffold then reports the bar's height as bottom MediaQuery padding to the pages.
class GlassNavBar extends StatelessWidget {
  const GlassNavBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<GlassNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const _barHeight = 68.0;
  static const _radius = _barHeight / 2; // capsule: always half the height
  static const _itemWidth = 84.0;
  static const _inset = 10.0; // inner padding around the items

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final colors = AppColors.of(context);
    final hide = Motion.of(context).normal;
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final bottomMargin = math.max(MediaQuery.paddingOf(context).bottom, 12.0);
    final fullHeight = _barHeight + bottomMargin;

    final bar = Container(
      width: items.length * _itemWidth + 2 * _inset,
      height: _barHeight,
      margin: EdgeInsets.only(bottom: bottomMargin),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_radius),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withValues(alpha: 0.12),
            blurRadius: 30,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(_radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Container(
            color: (dark ? colors.surface : colors.background).withValues(
              alpha: 0.55,
            ),
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(_radius),
              border: Border.all(
                color: colors.highlight.withValues(alpha: dark ? 0.18 : 0.45),
              ),
            ),
            child: Stack(
              children: [
                // Specular highlight: lit from above
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: _barHeight / 2,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            colors.highlight.withValues(alpha: 0.22),
                            colors.highlight.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                // Cells span the whole bar (the edge cells also cover the side padding),
                // so every tap on the bar lands on an item
                _Items(
                  items: items,
                  selectedIndex: selectedIndex,
                  onSelected: onSelected,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    // With the keyboard up the bar takes no space (no gap above the keyboard)
    // and slides/fades out; it slides back in when the keyboard closes.
    return SizedBox(
      height: keyboardOpen ? 0 : fullHeight,
      child: OverflowBox(
        alignment: Alignment.topCenter,
        minHeight: fullHeight,
        maxHeight: fullHeight,
        child: IgnorePointer(
          ignoring: keyboardOpen,
          child: AnimatedSlide(
            offset: keyboardOpen ? const Offset(0, 1) : Offset.zero,
            duration: hide,
            curve: Motion.curve,
            child: AnimatedOpacity(
              opacity: keyboardOpen ? 0 : 1,
              duration: hide,
              child: Align(alignment: Alignment.topCenter, child: bar),
            ),
          ),
        ),
      ),
    );
  }
}

class _Items extends StatelessWidget {
  const _Items({
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<GlassNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const _indicator = 52.0;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final x = items.length == 1
        ? 0.0
        : -1 + 2 * selectedIndex / (items.length - 1);

    return Stack(
      children: [
        // Selected-tab glass circle, slides between tabs (within the padded area)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: GlassNavBar._inset),
          child: AnimatedAlign(
            alignment: Alignment(x, 0),
            duration: Motion.of(context).slow,
            curve: Motion.curve,
            child: SizedBox(
              width: GlassNavBar._itemWidth,
              child: Center(
                child: Container(
                  width: _indicator,
                  height: _indicator,
                  decoration: BoxDecoration(
                    color: colors.accent.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  foregroundDecoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0, 0.5],
                      colors: [
                        colors.highlight.withValues(alpha: 0.25),
                        colors.highlight.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Row(
          children: [
            for (var i = 0; i < items.length; i++)
              // Full-height cell, no gaps: 84x68, plus the side padding for the edge cells
              SizedBox(
                width:
                    GlassNavBar._itemWidth +
                    (i == 0 ? GlassNavBar._inset : 0) +
                    (i == items.length - 1 ? GlassNavBar._inset : 0),
                height: double.infinity,
                child: _Item(
                  item: items[i],
                  selected: i == selectedIndex,
                  padding: EdgeInsets.only(
                    left: i == 0 ? GlassNavBar._inset : 0,
                    right: i == items.length - 1 ? GlassNavBar._inset : 0,
                  ),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onSelected(i);
                  },
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({
    required this.item,
    required this.selected,
    required this.onTap,
    this.padding = EdgeInsets.zero,
  });

  final GlassNavItem item;
  final bool selected;
  final VoidCallback onTap;

  /// Space inside the tappable cell that keeps the icon centered in its 84px slot.
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final motion = Motion.of(context);
    return Tooltip(
      message: item.label, // shown on long press
      excludeFromSemantics: true,
      child: Semantics(
        container:
            true, // its own node, so the three tabs aren't merged into one
        button: true,
        selected: selected,
        label: item.label,
        excludeSemantics: true,
        // Pressable = GestureDetector with HitTestBehavior.opaque over the whole cell
        child: Pressable(
          onTap: onTap,
          child: Padding(
            padding: padding,
            child: Center(
              child: TweenAnimationBuilder<Color?>(
                tween: ColorTween(
                  end: selected ? colors.accent : colors.textMuted,
                ),
                duration: motion.normal,
                curve: Motion.curve,
                builder: (context, color, _) => TweenAnimationBuilder<double>(
                  // Re-keyed on selection so the icon pops 0.9 -> 1.0 each time it becomes selected
                  key: ValueKey(selected),
                  tween: Tween(begin: selected ? 0.9 : 1.0, end: 1.0),
                  duration: motion.normal,
                  curve: Curves.easeOutBack,
                  builder: (context, scale, child) =>
                      Transform.scale(scale: scale, child: child),
                  child: AnimatedSwitcher(
                    duration: motion.fast,
                    child: Icon(
                      selected ? item.selectedIcon : item.icon,
                      key: ValueKey(selected),
                      size: 27,
                      color: color,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
