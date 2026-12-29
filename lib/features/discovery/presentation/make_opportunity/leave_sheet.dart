import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/layout/app_sheet.dart';

/// What happens to an unfinished opportunity.
enum LeaveChoice { keep, stay, discard }

/// Asks what to do with the words when the person leaves in the middle. Null
/// when closed, which means going on.
Future<LeaveChoice?> showLeaveSheet(BuildContext context) =>
    showAppSheet<LeaveChoice>(
      context,
      builder: (context) {
        final strings = AppLocalizations.of(context);
        return SheetBody(
          title: strings.opportunityLeaveTitle,
          message: strings.opportunityLeaveBody,
          children: [
            for (final (choice, label, kind) in [
              (
                LeaveChoice.keep,
                strings.opportunityLeaveKeep,
                WeCanButtonKind.primary,
              ),
              (
                LeaveChoice.stay,
                strings.opportunityLeaveStay,
                WeCanButtonKind.tonal,
              ),
              (
                LeaveChoice.discard,
                strings.opportunityLeaveThrow,
                WeCanButtonKind.dangerText,
              ),
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.small),
                child: WeCanButton(
                  label: label,
                  kind: kind,
                  onPressed: () => Navigator.of(context).pop(choice),
                ),
              ),
          ],
        );
      },
    );
