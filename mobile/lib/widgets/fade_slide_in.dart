import 'package:flutter/material.dart';

import '../theme/motion.dart';

/// Fades in and slides up 8px the first time it is built.
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({super.key, required this.child, this.animate = true});

  final Widget child;

  /// False shows the child immediately (e.g. a list item scrolled back into view).
  final bool animate;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this);
  late final _curve = CurvedAnimation(parent: _controller, curve: Motion.curve);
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
      _controller
        ..duration = duration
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
