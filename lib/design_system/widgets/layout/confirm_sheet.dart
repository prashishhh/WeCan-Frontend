import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/layout/app_sheet.dart';

/// Asks before a step that others notice or that is hard to undo. Returns
/// whether the person said yes; closing the sheet means no.
Future<bool> showConfirmSheet(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  required String cancelLabel,
}) async =>
    await showAppSheet<bool>(
      context,
      builder: (context) => SheetBody(
        title: title,
        message: message,
        children: [
          WeCanButton(
            label: confirmLabel,
            onPressed: () => Navigator.of(context).pop(true),
          ),
          const SizedBox(height: AppSpacing.extraSmall),
          WeCanButton(
            label: cancelLabel,
            kind: WeCanButtonKind.text,
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ],
      ),
    ) ??
    false;
