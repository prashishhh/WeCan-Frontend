import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/layout/app_sheet.dart';
import 'package:we_can/design_system/widgets/layout/page_bar.dart';
import 'package:we_can/design_system/widgets/media/avatar.dart';
import 'package:we_can/features/discovery/domain/now_people.dart';
import 'package:we_can/features/discovery/presentation/safety/safety_sheets.dart';

/// Asks once whether a meeting went well. It is there for the "no": report
/// and block are one tap away then. The answer stays on this phone and is
/// not kept.
class MetQuestion extends StatelessWidget {
  const MetQuestion({
    required this.person,
    required this.onYes,
    required this.onNo,
    super.key,
  });

  final NowPerson person;

  /// Closes the question. The way back does the same.
  final VoidCallback onYes;
  final VoidCallback onNo;

  static const _face = 168.0;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            PageBar(title: strings.nowName, onBack: onYes),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.screenEdge),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AppSpacing.contentMaxWidth,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: AppSpacing.medium),
                        Center(
                          child: Avatar(
                            photo: person.photo?.large,
                            size: _face,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.large),
                        Semantics(
                          header: true,
                          child: Text(
                            strings.nowMetTitle(person.name),
                            textAlign: TextAlign.center,
                            style: AppTypography.display.style(
                              Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.small),
                        Text(
                          strings.nowMetBody,
                          textAlign: TextAlign.center,
                          style: AppTypography.body.style(
                            AppPanelColors.of(context).secondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.extraLarge),
                        WeCanButton(label: strings.nowMetYes, onPressed: onYes),
                        const SizedBox(height: AppSpacing.small),
                        WeCanButton(
                          label: strings.nowMetNo,
                          kind: WeCanButtonKind.tonal,
                          onPressed: onNo,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// What can be done after a "no". Null when the person wants neither.
Future<SafetyChoice?> showMetHelp(
  BuildContext context, {
  required String name,
}) => showAppSheet<SafetyChoice>(
  context,
  builder: (context) {
    final strings = AppLocalizations.of(context);
    return SheetBody(
      title: strings.nowMetSorry,
      message: strings.nowMetSorryBody(name),
      children: [
        WeCanButton(
          label: strings.nowReportName(name),
          kind: WeCanButtonKind.tonal,
          onPressed: () => Navigator.of(context).pop(SafetyChoice.report),
        ),
        const SizedBox(height: AppSpacing.small),
        WeCanButton(
          label: strings.nowBlockName(name),
          kind: WeCanButtonKind.tonal,
          onPressed: () => Navigator.of(context).pop(SafetyChoice.block),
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
