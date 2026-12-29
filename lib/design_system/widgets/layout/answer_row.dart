import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';

/// A small label with its answer below. Pressing it opens the page or sheet
/// that changes the answer.
class AnswerRow extends StatelessWidget {
  const AnswerRow({
    required this.label,
    required this.value,
    required this.onTap,
    this.isLarge = false,
    super.key,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  /// In the largest letters and one line, for an answer that is the page.
  final bool isLarge;

  static const _maxScale = 1.6;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Pressable(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.small),
        child: PageInset(
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: _maxScale,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.extraSmall / 2,
              children: [
                Text(
                  label,
                  style: AppTypography.subheadline.style(
                    AppPanelColors.of(context).secondary,
                  ),
                ),
                if (isLarge)
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      value,
                      textScaler: TextScaler.noScaling,
                      style: AppTypography.day.style(scheme.primary),
                    ),
                  )
                else
                  Text(
                    value,
                    style: AppTypography.title3.style(scheme.onSurface),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
