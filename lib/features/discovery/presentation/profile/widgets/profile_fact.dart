import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';

/// One line of the profile: what it is about, and the answer.
class ProfileFact extends StatelessWidget {
  const ProfileFact({
    required this.label,
    required this.value,
    this.onAdd,
    super.key,
  });

  final String label;

  /// Empty while there is none.
  final String value;

  /// Leads to the question. Null when it is answered.
  final VoidCallback? onAdd;

  static const _label = 104.0;

  /// From here on both parts need the whole width.
  static const _largeText = 1.5;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final onAdd = this.onAdd;
    final name = Text(
      label,
      style: AppTypography.callout.style(AppPanelColors.of(context).secondary),
    );
    final answer = Text(
      onAdd == null ? value : AppLocalizations.of(context).profileAdd,
      style: AppTypography.callout
          .withWeight(FontWeight.w600)
          .style(onAdd == null ? scheme.onSurface : scheme.primary),
    );
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.extraSmall),
      child: MediaQuery.textScalerOf(context).scale(1) >= _largeText
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [name, answer],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: _label, child: name),
                Expanded(child: answer),
              ],
            ),
    );
    if (onAdd == null) return MergeSemantics(child: row);
    return Pressable(
      onTap: onAdd,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          heightFactor: 1,
          child: row,
        ),
      ),
    );
  }
}
