import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/round_icon_button.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';

/// One step of saying "I'm free": midnight blue in light and dark mode, the
/// way back at the top and the button at the lower edge. What does not fit
/// between them scrolls.
class StartLayout extends StatelessWidget {
  const StartLayout({
    required this.children,
    required this.isFirst,
    required this.onBack,
    required this.onNext,
    super.key,
  });

  /// Each one sets its own side margins with [StartInset], so a row can
  /// reach the edges.
  final List<Widget> children;

  /// The first step is closed, the others lead back.
  final bool isFirst;
  final VoidCallback onBack;

  /// Null while something is missing.
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppPanelColors.of(context).midnight,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.medium,
                    vertical: AppSpacing.extraSmall,
                  ),
                  child: RoundIconButton(
                    icon: isFirst ? AppIcons.close : AppIcons.back,
                    label: isFirst ? strings.close : strings.backLabel,
                    onPhoto: true,
                    onTap: onBack,
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.symmetric(
                    vertical: AppSpacing.medium,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: children,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.medium,
                ),
                child: StartInset(
                  child: WeCanButton(
                    label: strings.nowNext,
                    kind: onNext == null
                        ? WeCanButtonKind.onFeatureQuiet
                        : WeCanButtonKind.onFeature,
                    onPressed: onNext,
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

/// The side margins of [StartLayout], with a readable width on a tablet.
class StartInset extends StatelessWidget {
  const StartInset({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: AppSpacing.contentMaxWidth),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenEdge),
        child: SizedBox(width: double.infinity, child: child),
      ),
    ),
  );
}
