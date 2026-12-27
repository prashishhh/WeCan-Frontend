import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_motion.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';

/// Says the password changed, in the same large, plain style as the
/// welcome after signing in.
///
/// A row of password dots fills in one by one, as if typed, then settles;
/// the title rises in after it, followed by the explanation and the sign-in
/// button. With reduced motion everything simply appears.
class PasswordChangedView extends StatefulWidget {
  const PasswordChangedView({required this.onSignIn, super.key});

  final VoidCallback onSignIn;

  /// How long the entrance takes.
  static const duration = Duration(milliseconds: 1400);

  @override
  State<PasswordChangedView> createState() => _PasswordChangedViewState();
}

class _PasswordChangedViewState extends State<PasswordChangedView>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: PasswordChangedView.duration,
  );

  late final _title = _phase(0.42, 0.78);
  late final _body = _phase(0.55, 0.9);
  late final _action = _phase(0.68, 1);

  CurvedAnimation _phase(double begin, double end) => CurvedAnimation(
    parent: _controller,
    curve: Interval(begin, end, curve: AppMotion.standard),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _controller.value = 1;
    } else if (!_controller.isAnimating && _controller.value == 0) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    _action.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenEdge,
            0,
            AppSpacing.screenEdge,
            AppSpacing.medium,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(flex: 3),
              ExcludeSemantics(child: _Dots(progress: _controller)),
              const SizedBox(height: AppSpacing.large),
              _Rise(
                animation: _title,
                child: Semantics(
                  header: true,
                  liveRegion: true,
                  child: Text(
                    strings.passwordChangedTitle,
                    style: theme.textTheme.displayLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      height: 1.05,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.large),
              _Rise(
                animation: _body,
                child: Text(
                  strings.passwordChangedBody,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              const Spacer(flex: 4),
              _Rise(
                animation: _action,
                child: WeCanButton(
                  label: strings.signInWithNewPassword,
                  kind: WeCanButtonKind.dark,
                  onPressed: widget.onSignIn,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fades its child in while lifting it a few points.
class _Rise extends StatelessWidget {
  const _Rise({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) => Opacity(
        opacity: animation.value,
        child: Transform.translate(
          offset: Offset(0, AppMotion.entranceOffset * (1 - animation.value)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// Password dots that appear one after another during the first part of
/// [progress], each with a small pop, like a password being typed.
class _Dots extends StatelessWidget {
  const _Dots({required this.progress});

  final Animation<double> progress;

  static const _count = 8;
  static const _size = 12.0;

  /// The share of the entrance during which the dots appear.
  static const _typing = 0.45;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurface;
    return AnimatedBuilder(
      animation: progress,
      builder: (context, _) => Row(
        children: [
          for (var i = 0; i < _count; i++)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.small),
              child: Transform.scale(
                scale: _scale(i),
                child: Container(
                  width: _size,
                  height: _size,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Grows from nothing past full size and back, in its own slot of time.
  double _scale(int index) {
    final slot = _typing / _count;
    final local = ((progress.value - slot * index) / (slot * 2.2)).clamp(
      0.0,
      1.0,
    );
    if (local == 0) return 0;
    return 1 + 0.35 * math.sin(local * math.pi) * (1 - local);
  }
}
