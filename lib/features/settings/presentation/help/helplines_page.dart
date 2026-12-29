import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/pill_button.dart';
import 'package:we_can/design_system/widgets/layout/ask_page.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/features/settings/domain/helpline.dart';
import 'package:we_can/features/settings/presentation/help/helpline_caller.dart';

/// Numbers to call for help, none of which belong to WeCan.
class HelplinesPage extends ConsumerWidget {
  const HelplinesPage({required this.onBack, super.key});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    return AskPage(
      title: strings.helplinesTitle,
      hint: AskHint(strings.helplinesBody),
      isStep: true,
      onBack: onBack,
      children: [
        for (final line in Helpline.values)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.large),
            child: _Line(
              line: line,
              onCall: () => callHelpline(context, ref, line),
            ),
          ),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.line, required this.onCall});

  final Helpline line;
  final VoidCallback onCall;

  static const _maxScale = 1.3;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final name = strings.helpline(line.name);
    return PageInset(
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: _maxScale,
        child: Row(
          spacing: AppSpacing.medium,
          children: [
            Expanded(
              child: MergeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        line.number,
                        textScaler: TextScaler.noScaling,
                        style: AppTypography.day.style(
                          Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
                    Text(
                      name,
                      style: AppTypography.callout.style(
                        AppPanelColors.of(context).secondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            PillButton(
              label: strings.helpCallAction,
              semanticLabel: '${strings.helpCallAction}, $name',
              onTap: onCall,
            ),
          ],
        ),
      ),
    );
  }
}
