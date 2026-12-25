import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/brand/brand_intro.dart';
import 'package:we_can/design_system/theme/app_theme.dart';
import 'package:we_can/features/welcome/presentation/get_started/get_started_controller.dart';
import 'package:we_can/features/welcome/presentation/get_started/get_started_view.dart';
import 'package:we_can/features/welcome/presentation/welcome_providers.dart';

/// Opens the app: plays the logo animation, then shows Get Started to a
/// person new to this device, or moves straight on for a returning one.
///
/// The flow always uses the light theme: the logo and wordmark are drawn
/// for a light background, and the phone's splash screen is the same pale
/// grey in light and dark mode.
///
/// [onDone] leaves the launch flow. The app's router supplies it, so this
/// feature does not depend on where the app goes next.
class LaunchScreen extends ConsumerWidget {
  const LaunchScreen({required this.onDone, super.key});

  final VoidCallback onDone;

  /// Height of the landed logo; smaller on short phones such as the SE.
  static double logoHeightFor(Size screen) => screen.height < 700 ? 60 : 76;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Theme(
      data: AppTheme.light,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Builder(builder: (context) => _build(context, ref)),
      ),
    );
  }

  Widget _build(BuildContext context, WidgetRef ref) {
    final background = Theme.of(context).colorScheme.surfaceContainer;
    // Until the flag is read (a few milliseconds), the screen matches the
    // native splash so nothing flashes.
    final seen = ref.watch(getStartedSeenProvider).value;
    if (seen == null) return ColoredBox(color: background);
    final completing = ref.watch(getStartedControllerProvider);

    Future<void> complete() async {
      final proceed = await ref
          .read(getStartedControllerProvider.notifier)
          .complete();
      if (proceed && context.mounted) onDone();
    }

    return BrandIntro(
      background: background,
      logoHeight: logoHeightFor(MediaQuery.sizeOf(context)),
      onFinished: seen ? onDone : null,
      builder: (context, logoSlot) => seen
          ? Scaffold(backgroundColor: background, body: logoSlot)
          : GetStartedView(
              logoSlot: logoSlot,
              onContinue: completing ? null : complete,
            ),
    );
  }
}
