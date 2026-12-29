import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/widgets/layout/confirm_sheet.dart';

/// Asks before the person hides their profile. Returns whether they are
/// sure.
Future<bool> confirmHide(BuildContext context) {
  final strings = AppLocalizations.of(context);
  return showConfirmSheet(
    context,
    title: strings.profileHideTitle,
    message: strings.profileHideBody,
    confirmLabel: strings.profileHide,
    cancelLabel: strings.profileKeepVisible,
  );
}
