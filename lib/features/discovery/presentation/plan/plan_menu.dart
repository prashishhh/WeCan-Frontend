import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/layout/app_sheet.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';

enum PlanMenuChoice { people, updates, edit, cancel }

/// What the person can still do with their own plan, behind the three dots.
/// Null when they closed it.
Future<PlanMenuChoice?> showPlanMenu(
  BuildContext context, {
  required String title,
  required PlanType type,
  required List<PlanMenuChoice> choices,
}) => showAppSheet<PlanMenuChoice>(
  context,
  builder: (context) {
    final strings = AppLocalizations.of(context);
    return SheetBody(
      title: title,
      children: [
        for (final choice in choices)
          SheetRow(
            label: switch (choice) {
              PlanMenuChoice.people => strings.planMenuPeople,
              PlanMenuChoice.updates => strings.planAllUpdates,
              PlanMenuChoice.edit => strings.draftEdit,
              PlanMenuChoice.cancel => switch (type) {
                PlanType.activity => strings.planMenuCancelActivity,
                PlanType.event => strings.planMenuCancelEvent,
              },
            },
            isDanger: choice == PlanMenuChoice.cancel,
            onTap: () => Navigator.of(context).pop(choice),
          ),
        const SizedBox(height: AppSpacing.small),
        WeCanButton(
          label: strings.close,
          kind: WeCanButtonKind.tonal,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  },
);
