import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/layout/app_sheet.dart';

/// What the three dots beside somebody offer.
enum PersonOption { profile, remove, report, reportNote, block }

/// Opens the menu about [name]. Report and Block are always in it, so
/// nobody has to look for them.
Future<PersonOption?> showPersonMenu(
  BuildContext context, {
  required String name,
  bool hasProfile = false,
  bool isConnected = false,
  bool hasNote = false,
}) => showAppSheet<PersonOption>(
  context,
  builder: (context) {
    final strings = AppLocalizations.of(context);
    return SheetBody(
      title: name,
      message: strings.meetNotTold(name),
      children: [
        for (final (option, label) in [
          if (hasProfile) (PersonOption.profile, strings.meetSeeProfile),
          if (isConnected) (PersonOption.remove, strings.meetRemove),
          if (hasNote)
            (PersonOption.reportNote, strings.meetReportNote)
          else
            (PersonOption.report, strings.reportAction),
          (PersonOption.block, strings.blockAction),
        ])
          SheetRow(
            label: label,
            isDanger: option == PersonOption.block,
            onTap: () => Navigator.of(context).pop(option),
          ),
        const SizedBox(height: AppSpacing.small),
        WeCanButton(
          label: strings.cancel,
          kind: WeCanButtonKind.tonal,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  },
);
