import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';
import '../theme/motion.dart';

const _shieldAsset = 'assets/branding/shield.png';
const _wordmarkAsset = 'assets/branding/wordmark.png';

/// Shows the animated North American University logo over [child] at launch, then fades into it.
///
/// [child] is built underneath from the start, so the app (and its server
/// health check) is ready by the time the splash fades out.
class SplashOverlay extends StatefulWidget {
  const SplashOverlay({super.key, required this.child});

  final Widget child;

  @override
  State<SplashOverlay> createState() => _SplashOverlayState();
}

class _SplashOverlayState extends State<SplashOverlay> {
  bool _fading = false;
  bool _done = false;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // The app underneath is hidden from accessibility until the splash is gone
        ExcludeSemantics(excluding: !_done, child: widget.child),
        if (!_done)
          IgnorePointer(
            ignoring: _fading,
            child: AnimatedOpacity(
              opacity: _fading ? 0 : 1,
              duration: Motion.of(context).slow,
              curve: Motion.curve,
              onEnd: () => setState(() => _done = true),
              child: _SplashScreen(onFinished: _finish),
            ),
          ),
      ],
    );
  }

  void _finish() {
    if (!mounted) return;
    // With reduce motion the fade is zero-length and AnimatedOpacity may not call onEnd
    if (Motion.of(context).slow == Duration.zero) {
      setState(() => _done = true);
    } else {
      setState(() => _fading = true);
    }
  }
}

class _SplashScreen extends StatefulWidget {
  const _SplashScreen({required this.onFinished});

  final VoidCallback onFinished;

  @override
  State<_SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<_SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: Motion.splash)
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed) widget.onFinished();
    })
    ..forward();

  // Timeline, as fractions of Motion.splash:
  //   shield scales up and fades in -> wordmark rises in -> caption fades in -> hold
  late final _shield = CurvedAnimation(parent: _controller, curve: const Interval(0, 0.35, curve: Curves.easeOutBack));
  late final _shieldFade = CurvedAnimation(parent: _controller, curve: const Interval(0, 0.25, curve: Motion.curve));
  late final _wordmark = CurvedAnimation(parent: _controller, curve: const Interval(0.25, 0.55, curve: Motion.curve));
  late final _caption = CurvedAnimation(parent: _controller, curve: const Interval(0.45, 0.7, curve: Motion.curve));

  bool _precached = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_precached) {
      _precached = true;
      precacheImage(const AssetImage(_shieldAsset), context);
      precacheImage(const AssetImage(_wordmarkAsset), context);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final text = AppTextStyles.of(context);
    // Reduce motion: everything is shown at rest for the whole splash
    final still = Motion.of(context).slow == Duration.zero;
    double at(Animation<double> a) => still ? 1 : a.value;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      // Material (not ColoredBox): the splash sits above the Scaffold, so Text needs a
      // Material ancestor for its default style
      child: Material(
        color: colors.brand,
        child: Center(
          child: Semantics(
            label: 'North American University, Graduate Policy Assistant',
            excludeSemantics: true,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final rise = (1 - at(_wordmark)) * AppSpacing.md;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Opacity(
                      opacity: at(_shieldFade).clamp(0, 1),
                      child: Transform.scale(
                        scale: 0.8 + 0.2 * at(_shield),
                        child: Image.asset(_shieldAsset, width: _shieldWidth),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Opacity(
                      opacity: at(_wordmark),
                      child: Transform.translate(
                        offset: Offset(0, rise),
                        child: Image.asset(_wordmarkAsset, width: _wordmarkWidth),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Opacity(
                      opacity: at(_caption),
                      child: Text(
                        'Graduate Policy Assistant',
                        style: text.subhead.copyWith(color: colors.onBrand.withValues(alpha: 0.75)),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

// Logo sizes in logical pixels; the source PNGs are 4.5x (wordmark) and 5.6x
// (shield), so they stay sharp on 3x screens.
const double _shieldWidth = 128;
const double _wordmarkWidth = 248;
