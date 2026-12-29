import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/layout/ask_page.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';

/// A page with one name to write, and a line of help right below it.
class NameQuestion extends StatelessWidget {
  const NameQuestion({
    required this.label,
    required this.field,
    required this.hint,
    required this.isBusy,
    required this.onClose,
    required this.onSave,
    super.key,
  });

  final String label;
  final Widget field;
  final Widget hint;
  final bool isBusy;
  final VoidCallback onClose;

  /// Null while the name cannot be saved.
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !isBusy,
    child: AskPage(
      onBack: isBusy ? null : onClose,
      buttonLabel: AppLocalizations.of(context).save,
      isBusy: isBusy,
      onDone: onSave,
      children: [
        PageInset(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.extraSmall,
            children: [
              ExcludeSemantics(
                child: Text(
                  label,
                  style: AppTypography.headline.style(
                    AppPanelColors.of(context).secondary,
                  ),
                ),
              ),
              field,
              hint,
            ],
          ),
        ),
      ],
    ),
  );
}
