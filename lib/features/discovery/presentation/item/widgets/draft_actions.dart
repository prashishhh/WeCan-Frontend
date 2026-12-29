import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/features/discovery/presentation/widgets/small_link.dart';

/// What the person can do with a plan that only they see.
class DraftActions extends StatelessWidget {
  const DraftActions({
    required this.isBusy,
    required this.onPublish,
    required this.onEdit,
    required this.onDelete,
    super.key,
  });

  /// Whether something is being sent. Nothing else starts meanwhile.
  final bool isBusy;
  final VoidCallback onPublish;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          strings.draftNote,
          textAlign: TextAlign.center,
          style: AppTypography.footnote.style(
            AppPanelColors.of(context).onFeatureSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.medium),
        WeCanButton(
          label: strings.makePlanPublish,
          kind: WeCanButtonKind.onFeature,
          loading: isBusy,
          onPressed: onPublish,
        ),
        const SizedBox(height: AppSpacing.small),
        WeCanButton(
          label: strings.draftEdit,
          kind: WeCanButtonKind.onFeatureQuiet,
          onPressed: isBusy ? null : onEdit,
        ),
        SmallLink(label: strings.draftDelete, onTap: isBusy ? null : onDelete),
      ],
    );
  }
}
