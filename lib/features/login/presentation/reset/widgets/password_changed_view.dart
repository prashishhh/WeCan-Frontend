import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_motion.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/features/login/presentation/reset/widgets/snapping_lock.dart';

/// Celebrates a changed password, in the spirit of a game's success screen.
///
/// A padlock with the WE CAN eyes pops in, its shackle clicks shut with a
/// small burst, and it blinks and smiles; then the title, the note that
/// every device was signed out and the sign-in button rise in below. The
/// animation runs once and stops. With reduced motion the finished picture
/// and the text simply appear.
class PasswordChangedView extends StatefulWidget {
  const PasswordChangedView({required this.onSignIn, super.key});

  final VoidCallback onSignIn;

  /// How long the celebration takes.
  static const duration = Duration(milliseconds: 2600);

  @override
  State<PasswordChangedView> createState() => _PasswordChangedViewState();
}

class _PasswordChangedViewState extends State<PasswordChangedView>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: PasswordChangedView.duration,
  );

  /// The picture plays over the first part; the text follows.
  late final _picture = _controller.drive(
    CurveTween(curve: const Interval(0, .78)),
  );
  late final _title = _phase(.62, .84);
  late final _body = _phase(.7, .92);
  late final _action = _phase(.78, 1);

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
              // Its own layer, so only the picture repaints while it moves.
              RepaintBoundary(
                child: ExcludeSemantics(
                  child: SizedBox(
                    height: 220,
                    child: AnimatedBuilder(
                      animation: _picture,
                      builder: (context, _) => CustomPaint(
                        painter: SnappingLock(
                          progress: reduced ? 1 : _picture.value,
                          body: scheme.primary,
                          shackle: scheme.onSurface,
                          face: scheme.onPrimary,
                          spark: scheme.primary,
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
                  label: strings.signIn,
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
