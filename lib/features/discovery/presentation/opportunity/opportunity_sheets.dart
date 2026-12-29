import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/layout/app_sheet.dart';
import 'package:we_can/features/discovery/domain/profile_step.dart';
import 'package:we_can/features/discovery/presentation/home/home_controller.dart';

/// One row of a menu. Red when it takes something away.
typedef MenuRow<T> = ({T value, String label, bool isDanger});

/// What can be done with something, one row each. Null when closed.
Future<T?> showRowsSheet<T>(
  BuildContext context, {
  required String title,
  required List<MenuRow<T>> rows,
}) => showAppSheet<T>(
  context,
  builder: (context) => SheetBody(
    title: title,
    children: [
      for (final (:value, :label, :isDanger) in rows)
        SheetRow(
          label: label,
          isDanger: isDanger,
          onTap: () => Navigator.of(context).pop(value),
        ),
      const SizedBox(height: AppSpacing.small),
      WeCanButton(
        label: AppLocalizations.of(context).cancel,
        kind: WeCanButtonKind.tonal,
        onPressed: () => Navigator.of(context).pop(),
      ),
    ],
  ),
);

/// Explains something that ended a step, with one way on. Returns whether
/// the person took it. Without [actionLabel] it can only be closed.
Future<bool> showNewsSheet(
  BuildContext context, {
  required String title,
  required String message,
  required String closeLabel,
  String? actionLabel,
}) async =>
    await showAppSheet<bool>(
      context,
      builder: (context) => SheetBody(
        title: title,
        message: message,
        children: [
          if (actionLabel != null) ...[
            WeCanButton(
              label: actionLabel,
              onPressed: () => Navigator.of(context).pop(true),
            ),
            const SizedBox(height: AppSpacing.small),
          ],
          WeCanButton(
            label: closeLabel,
            kind: actionLabel == null
                ? WeCanButtonKind.primary
                : WeCanButtonKind.tonal,
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ],
      ),
    ) ??
    false;

/// Says what the profile still needs, step by step. Returns whether the
/// person wants to finish it now.
Future<bool> showProfileNeeded(
  BuildContext context,
  WidgetRef ref, {
  required String message,
}) async {
  // The home page knows what is missing. The sheet is fine without it.
  final steps =
      ref.read(homeControllerProvider).value?.openSteps ??
      const <ProfileStep>[];
  final strings = AppLocalizations.of(context);
  return await showAppSheet<bool>(
        context,
        builder: (context) {
          void finish() => Navigator.of(context).pop(true);
          return SheetBody(
            title: strings.opportunityProfileTitle(steps.length),
            message: message,
            children: [
              for (final step in steps)
                SheetRow(
                  label: strings.opportunityProfileStep(step.name),
                  onTap: finish,
                ),
              const SizedBox(height: AppSpacing.small),
              WeCanButton(
                label: strings.opportunityProfileFinish,
                onPressed: finish,
              ),
              const SizedBox(height: AppSpacing.small),
              WeCanButton(
                label: strings.notNow,
                kind: WeCanButtonKind.tonal,
                onPressed: () => Navigator.of(context).pop(false),
              ),
            ],
          );
        },
      ) ??
      false;
}
