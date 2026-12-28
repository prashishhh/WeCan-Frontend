import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/layout/app_sheet.dart';

/// Asks for the answer to a connection request. True accepts, false
/// declines, and null leaves it for later.
Future<bool?> showAnswerSheet(BuildContext context, {required String name}) =>
    showAppSheet<bool>(
      context,
      builder: (context) {
        final strings = AppLocalizations.of(context);
        return SheetBody(
          title: strings.answerTitle(name),
          message: strings.answerBody,
          children: [
            WeCanButton(
              label: strings.answerAccept,
              onPressed: () => Navigator.of(context).pop(true),
            ),
            const SizedBox(height: AppSpacing.small),
            WeCanButton(
              label: strings.answerDecline,
              kind: WeCanButtonKind.tonal,
              onPressed: () => Navigator.of(context).pop(false),
            ),
            const SizedBox(height: AppSpacing.extraSmall),
            WeCanButton(
              label: strings.notNow,
              kind: WeCanButtonKind.text,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        );
      },
    );
