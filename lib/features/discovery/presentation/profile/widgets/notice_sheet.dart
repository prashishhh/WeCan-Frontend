import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/layout/app_sheet.dart';

/// Explains something the person cannot change right now.
Future<void> showNoticeSheet(
  BuildContext context, {
  required String title,
  required String message,
}) => showAppSheet<void>(
  context,
  builder: (context) => SheetBody(
    title: title,
    message: message,
    children: [
      WeCanButton(
        label: AppLocalizations.of(context).ok,
        onPressed: () => Navigator.of(context).pop(),
      ),
    ],
  ),
);
