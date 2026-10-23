import 'package:flutter/widgets.dart';

/// Animation timings. All durations are zero when the user has turned on
/// "reduce motion" (MediaQuery.disableAnimations).
class Motion {
  const Motion._(this.fast, this.normal, this.slow, this.pulse);

  final Duration fast;
  final Duration normal;
  final Duration slow;

  /// One half-cycle of a looping "loading" pulse; zero means don't loop.
  final Duration pulse;

  static const curve = Curves.easeOutCubic;

  static const _standard = Motion._(
    Duration(milliseconds: 150),
    Duration(milliseconds: 250),
    Duration(milliseconds: 350),
    Duration(milliseconds: 800),
  );
  static const _reduced = Motion._(Duration.zero, Duration.zero, Duration.zero, Duration.zero);

  static Motion of(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) ? _reduced : _standard;
}
