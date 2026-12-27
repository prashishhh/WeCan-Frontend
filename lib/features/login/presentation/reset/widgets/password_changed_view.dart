import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/brand/we_can_logo.dart';
import 'package:we_can/design_system/tokens/app_motion.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';

/// Celebrates a changed password with the WE CAN characters.
///
/// The two characters from the launch animation drop in, jump and
/// high-five, and a small burst of confetti marks the moment; then the
/// title, the note that every device was signed out and the sign-in button
/// rise in below. With reduced motion the characters and the text simply
/// appear.
class PasswordChangedView extends StatefulWidget {
  const PasswordChangedView({required this.onSignIn, super.key});

  final VoidCallback onSignIn;

  /// How long the celebration takes.
  static const duration = Duration(milliseconds: 2400);

  @override
  State<PasswordChangedView> createState() => _PasswordChangedViewState();
}

class _PasswordChangedViewState extends State<PasswordChangedView>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: PasswordChangedView.duration,
  );

  /// The characters' story, stopped at the high-five, before they unfold
  /// into the logo.
  late final _story = _controller.drive(
    Tween<double>(
      begin: 0,
      end: _highFive,
    ).chain(CurveTween(curve: const Interval(0, _storyEnd))),
  );
  late final _title = _phase(.58, .8);
  late final _body = _phase(.66, .9);
  late final _action = _phase(.74, 1);

  /// Where [WeCanLogo.animated] has the characters meet in the high-five,
  /// smiling, side by side.
  static const _highFive = .51;

  /// The share of the celebration the characters take.
  static const _storyEnd = .7;

  /// Where the hands meet, as a share of the celebration.
  static const _meet = .435 / _highFive * _storyEnd;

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
    final reduced = AppMotion.reduced(context);
    // The story's canvas is twice the mark; drawn wide so the characters
    // are a good size, and allowed past the screen edges, which stay empty.
    final width = MediaQuery.sizeOf(context).width * 1.7;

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
              const Spacer(flex: 2),
              ExcludeSemantics(
                child: SizedBox(
                  height: width / WeCanLogo.aspectRatio * .48,
                  child: OverflowBox(
                    maxWidth: width,
                    maxHeight: width / WeCanLogo.aspectRatio,
                    child: AnimatedBuilder(
                      animation: _controller,
                      builder: (context, _) => CustomPaint(
                        size: Size(width, width / WeCanLogo.aspectRatio),
                        painter: WeCanLogo.animated(
                          reduced ? _highFive : _story.value,
                        ),
                        foregroundPainter: _Confetti(
                          // The burst starts as the hands meet.
                          progress: const Interval(
                            _meet,
                            1,
                          ).transform(_controller.value),
                          colors: [
                            scheme.primary,
                            scheme.onSurface,
                            scheme.primaryContainer,
                            scheme.outlineVariant,
                          ],
                          hidden: reduced,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.extraLarge),
              _Rise(
                animation: _title,
                child: Semantics(
                  header: true,
                  liveRegion: true,
                  child: Text(
                    strings.passwordChangedTitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.smallMedium),
              _Rise(
                animation: _body,
                child: Text(
                  strings.passwordChangedBody,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              const Spacer(flex: 3),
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

/// A small burst of squares and dots from above the characters' heads that
/// drifts out, turns and fades, at [progress] from 0 to 1.
class _Confetti extends CustomPainter {
  const _Confetti({
    required this.progress,
    required this.colors,
    required this.hidden,
  });

  final double progress;
  final List<Color> colors;
  final bool hidden;

  /// Direction (radians from straight up), distance and size of each piece,
  /// fixed so every run looks the same.
  static const _pieces = [
    (-1.3, .7, 10.0),
    (-1.0, .95, 8.0),
    (-.75, .8, 12.0),
    (-.5, 1.0, 7.0),
    (-.3, .75, 11.0),
    (-.1, .95, 8.0),
    (.1, .7, 12.0),
    (.3, 1.0, 7.0),
    (.5, .8, 11.0),
    (.75, .95, 8.0),
    (1.0, .75, 12.0),
    (1.3, .9, 7.0),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (hidden || progress <= 0 || progress >= 1) return;
    final origin = Offset(size.width / 2, size.height * .38);
    final reach = size.width * .26;
    final out = Curves.easeOutCubic.transform(progress);
    final fade = 1 - Curves.easeIn.transform(progress);
    for (final (index, (angle, distance, side)) in _pieces.indexed) {
      final offset =
          Offset(math.sin(angle), -math.cos(angle)) * (reach * distance * out);
      // A little gravity, so pieces fall back as they fade.
      final center = origin + offset + Offset(0, 40 * progress * progress);
      final paint = Paint()
        ..color = colors[index % colors.length].withValues(alpha: fade);
      canvas
        ..save()
        ..translate(center.dx, center.dy)
        ..rotate(angle + progress * math.pi * (index.isEven ? 1.5 : -1.5));
      if (index % 3 == 0) {
        canvas.drawCircle(Offset.zero, side / 2, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: side, height: side),
            const Radius.circular(2),
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_Confetti oldDelegate) =>
      progress != oldDelegate.progress || hidden != oldDelegate.hidden;
}
