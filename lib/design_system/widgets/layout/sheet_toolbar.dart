import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/round_icon_button.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';

/// The one way out at the top of a `SheetPage`.
class SheetToolbar extends StatelessWidget {
  const SheetToolbar({required this.onBack, this.isStep = false, super.key});

  /// The room it takes below the clock of the phone.
  static const height = AppSpacing.minTapTarget + AppSpacing.extraSmall * 2;

  final VoidCallback onBack;

  /// Whether it leads back to the page before, instead of closing this one.
  final bool isStep;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Align(
      alignment: AlignmentDirectional.topStart,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.medium,
          vertical: AppSpacing.extraSmall,
        ),
        child: RoundIconButton(
          icon: isStep ? AppIcons.back : AppIcons.close,
          label: isStep ? strings.backLabel : strings.close,
          onPhoto: true,
          onTap: onBack,
        ),
      ),
    );
  }
}
