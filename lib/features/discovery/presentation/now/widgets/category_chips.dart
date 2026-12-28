import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_motion.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/features/discovery/domain/choice.dart';

/// A row that scrolls sideways, for choosing one thing or none. Pressing
/// the chosen one again clears it.
class CategoryChips extends StatefulWidget {
  const CategoryChips({
    required this.categories,
    required this.chosen,
    required this.onChanged,
    super.key,
  });

  final List<Choice> categories;

  /// The code of the chosen category.
  final String? chosen;
  final ValueChanged<String?> onChanged;

  @override
  State<CategoryChips> createState() => _CategoryChipsState();
}

class _CategoryChipsState extends State<CategoryChips> {
  final _chosenKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    // The last choice may stand outside the screen. It must be seen before
    // it is said to others again.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final chosen = _chosenKey.currentContext;
      if (chosen != null) Scrollable.ensureVisible(chosen, alignment: 0.5);
    });
  }

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    explicitChildNodes: true,
    label: AppLocalizations.of(context).nowCategories,
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.large),
      child: Row(
        spacing: AppSpacing.small,
        children: [
          for (final category in widget.categories)
            _Chip(
              key: category.code == widget.chosen ? _chosenKey : null,
              label: category.name,
              isChosen: category.code == widget.chosen,
              onTap: () {
                AppHaptics.selection();
                widget.onChanged(
                  category.code == widget.chosen ? null : category.code,
                );
              },
            ),
        ],
      ),
    ),
  );
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.isChosen,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool isChosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppPanelColors.of(context);
    return Pressable(
      onTap: onTap,
      selected: isChosen,
      radius: AppRadius.pill,
      child: AnimatedContainer(
        duration: AppMotion.fast,
        constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.medium,
          vertical: AppSpacing.smallMedium,
        ),
        decoration: ShapeDecoration(
          color: isChosen ? colors.onFeature : colors.featureTrack,
          shape: const StadiumBorder(),
        ),
        child: Text(
          label,
          style: AppTypography.subheadline
              .withWeight(FontWeight.w600)
              .style(isChosen ? colors.midnight : colors.onFeature),
        ),
      ),
    );
  }
}
