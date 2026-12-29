import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/layout/feature_words.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/design_system/widgets/layout/sheet_page.dart';
import 'package:we_can/design_system/widgets/layout/sheet_toolbar.dart';
import 'package:we_can/features/users/domain/account_deletion.dart';
import 'package:we_can/features/users/presentation/names/names_text.dart';

/// The last page after leaving: how to come back, and until when.
class FarewellPage extends StatelessWidget {
  /// After a break has started.
  const FarewellPage.forBreak({required this.onDone, super.key})
    : deletion = null,
      name = null;

  /// After the account was deleted. [name] is null when it is not known.
  const FarewellPage.forDeletion({
    required AccountDeletion this.deletion,
    required this.name,
    required this.onDone,
    super.key,
  });

  final AccountDeletion? deletion;
  final String? name;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final deletion = this.deletion;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onDone();
      },
      child: SheetPage(
        toolbar: SheetToolbar(onBack: onDone),
        toolbarHeight: SheetToolbar.height,
        top: deletion == null
            ? FeatureWords(
                first: strings.breakSeeYou,
                second: strings.breakSoon,
                message: strings.breakNow,
              )
            : FeatureWords(
                first: strings.deletedGoodbye,
                second: name ?? strings.deletedForNow,
                message: strings.deletedOn(
                  namesDate(deletion.deletesAt, strings),
                ),
              ),
        buttons: [WeCanButton(label: strings.done, onPressed: onDone)],
        child: PageInset(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.large,
            children: [
              Text(
                deletion == null ? strings.breakReturn : strings.deletedKeep,
                style: AppTypography.title2.style(
                  Theme.of(context).colorScheme.onSurface,
                ),
              ),
              if (deletion?.needsAppleStep ?? false)
                Text(
                  strings.deletedApple,
                  style: AppTypography.body.style(
                    AppPanelColors.of(context).secondary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
