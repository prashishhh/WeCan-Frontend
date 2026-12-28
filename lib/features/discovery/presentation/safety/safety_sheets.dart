import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/layout/app_sheet.dart';
import 'package:we_can/design_system/widgets/layout/confirm_sheet.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/report_reason.dart';

enum SafetyChoice { report, block }

/// The menu behind the three dots. Only a person can be blocked; everything
/// can be reported. [message] replaces the usual sentence.
Future<SafetyChoice?> showSafetyMenu(
  BuildContext context, {
  required String title,
  required ItemType type,
  String? message,
}) => showAppSheet<SafetyChoice>(
  context,
  builder: (context) {
    final strings = AppLocalizations.of(context);
    void choose(SafetyChoice choice) => Navigator.of(context).pop(choice);
    final isPerson = type == ItemType.person;
    return SheetBody(
      title: title,
      message:
          message ?? (isPerson ? strings.personMenuBody : strings.itemMenuBody),
      children: [
        SheetRow(
          label: strings.reportAction,
          icon: AppIcons.report,
          onTap: () => choose(SafetyChoice.report),
        ),
        if (isPerson)
          SheetRow(
            label: strings.blockAction,
            icon: AppIcons.block,
            onTap: () => choose(SafetyChoice.block),
          ),
        const _CloseButton(),
      ],
    );
  },
);

/// Asks what is wrong. When somebody may be in danger, it first says whom
/// to call. Returns null when the person changed their mind.
Future<ReportReason?> chooseReportReason(
  BuildContext context, {
  required ItemType type,
}) async {
  final reason = await showAppSheet<ReportReason>(
    context,
    builder: (context) {
      final strings = AppLocalizations.of(context);
      return SheetBody(
        title: strings.reportTitle,
        message: strings.reportBody,
        children: [
          for (final reason in ReportReason.of(type))
            SheetRow(
              label: strings.reportReason(reason.name),
              onTap: () => Navigator.of(context).pop(reason),
            ),
          const _CloseButton(),
        ],
      );
    },
  );
  if (reason == null || !reason.isCritical) return reason;
  if (!context.mounted) return null;
  final strings = AppLocalizations.of(context);
  final send = await showConfirmSheet(
    context,
    title: strings.dangerTitle,
    message: strings.dangerBody(reason.name),
    confirmLabel: strings.dangerSend,
    cancelLabel: strings.cancel,
  );
  return send ? reason : null;
}

Future<bool> confirmBlock(BuildContext context, {required String name}) {
  final strings = AppLocalizations.of(context);
  return showConfirmSheet(
    context,
    title: strings.blockTitle(name),
    message: strings.blockBody,
    confirmLabel: strings.blockAction,
    cancelLabel: strings.cancel,
  );
}

class _CloseButton extends StatelessWidget {
  const _CloseButton();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.extraSmall),
    child: WeCanButton(
      label: AppLocalizations.of(context).cancel,
      kind: WeCanButtonKind.text,
      onPressed: () => Navigator.of(context).pop(),
    ),
  );
}
