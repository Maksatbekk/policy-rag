import 'package:flutter/material.dart';

import '../theme/motion.dart';

/// Fades in and slides up 8px the first time it is built.
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({super.key, required this.child, this.animate = true, this.delay = Duration.zero});

  final Widget child;

  /// Wait before starting, for staggering a group (part of the same animation, so no timers).
  final Duration delay;

  /// False shows the child immediately (e.g. a list item scrolled back into view).
  final bool animate;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this);
  late CurvedAnimation _curve = CurvedAnimation(parent: _controller, curve: Motion.curve);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final duration = Motion.of(context).normal;
    if (!widget.animate || duration == Duration.zero) {
      _controller.value = 1;
    } else {
      final total = duration + widget.delay;
      if (widget.delay > Duration.zero) {
        _curve.dispose();
        final start = widget.delay.inMicroseconds / total.inMicroseconds;
        _curve = CurvedAnimation(parent: _controller, curve: Interval(start, 1, curve: Motion.curve));
      }
      _controller
        ..duration = total
        ..forward();
    }
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curve,
      builder: (context, child) => Opacity(
        opacity: _curve.value,
        child: Transform.translate(offset: Offset(0, 8 * (1 - _curve.value)), child: child),
      ),
      child: widget.child,
    );
  }
}
