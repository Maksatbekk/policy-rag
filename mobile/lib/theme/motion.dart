import 'package:flutter/widgets.dart';

/// Animation timings. All durations are zero when the user has turned on
/// "reduce motion" (MediaQuery.disableAnimations).
class Motion {
  const Motion._(this.fast, this.normal, this.slow, this.pulse, this.reveal, this.stagger);

  final Duration fast;
  final Duration normal;
  final Duration slow;

  /// One half-cycle of a looping "loading" pulse; zero means don't loop.
  final Duration pulse;

  /// Fade of one piece in a staged reveal (a word of an answer, a source row).
  final Duration reveal;

  /// Delay between consecutive pieces of a staged reveal.
  final Duration stagger;

  static const curve = Curves.easeOutCubic;

  /// How long the launch splash stays up before it fades into the app. Unlike the
  /// durations above this is not zero with reduce motion: the logo then shows
  /// without moving for the same time.
  static const splash = Duration(milliseconds: 2400);

  static const _standard = Motion._(
    Duration(milliseconds: 150),
    Duration(milliseconds: 250),
    Duration(milliseconds: 350),
    Duration(milliseconds: 800),
    Duration(milliseconds: 320),
    Duration(milliseconds: 22),
  );
  static const _reduced =
      Motion._(Duration.zero, Duration.zero, Duration.zero, Duration.zero, Duration.zero, Duration.zero);

  static Motion of(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) ? _reduced : _standard;
}
