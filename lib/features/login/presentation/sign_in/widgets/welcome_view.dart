import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/brand/we_can_wordmark.dart';
import 'package:we_can/design_system/tokens/app_motion.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';

/// The short welcome after signing in: a large title over the living
/// wordmark, on a plain background.
///
/// The title rises in first and the wordmark settles after it. With
/// reduced motion both simply appear.
class WelcomeView extends StatefulWidget {
  const WelcomeView({required this.firstTime, super.key});

  /// "Welcome to" after creating the account; "Welcome back" otherwise.
  final bool firstTime;

  @override
  State<WelcomeView> createState() => _WelcomeViewState();
}

class _WelcomeViewState extends State<WelcomeView>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 950),
  );

  late final _title = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.15, 0.75, curve: AppMotion.standard),
  );
  late final _mark = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.35, 1, curve: AppMotion.standard),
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
    _mark.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final lead = widget.firstTime ? strings.welcomeTo : strings.welcomeBack;
    final width = MediaQuery.sizeOf(context).width;

    return ColoredBox(
      color: theme.colorScheme.surface,
      child: Center(
        child: Semantics(
          header: true,
          liveRegion: true,
          label: '$lead ${strings.appName}',
          excludeSemantics: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FadeTransition(
                opacity: _title,
                child: SlideTransition(
                  position: _title.drive(
                    Tween(begin: const Offset(0, 0.25), end: Offset.zero),
                  ),
                  child: Text(
                    lead,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.displayLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      height: 1.05,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.medium),
              FadeTransition(
                opacity: _mark,
                child: ScaleTransition(
                  scale: _mark.drive(Tween(begin: 0.94, end: 1)),
                  child: WeCanWordmark(
                    width: (width * 0.74).clamp(220, 320),
                    semanticLabel: strings.appName,
                    idle: true,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
