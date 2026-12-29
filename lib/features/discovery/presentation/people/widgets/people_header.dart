import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/pill_button.dart';
import 'package:we_can/design_system/widgets/buttons/round_icon_button.dart';
import 'package:we_can/design_system/widgets/inputs/word_chip.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';

/// The parts of the People tab.
enum PeoplePart { list, cards, yours }

/// The title of the tab with what lies behind it, above [PeopleParts].
class PeopleHeader extends StatelessWidget {
  const PeopleHeader({
    required this.onRequests,
    required this.onFind,
    required this.parts,
    super.key,
  });

  final VoidCallback onRequests;
  final VoidCallback onFind;
  final Widget parts;

  static const _maxScale = 1.2;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenEdge,
            AppSpacing.small,
            AppSpacing.medium,
            AppSpacing.small,
          ),
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: _maxScale,
            child: Row(
              spacing: AppSpacing.small,
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      strings.tabPeople,
                      maxLines: 1,
                      style: AppTypography.largeTitle.style(
                        Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
                ),
                PillButton(
                  label: strings.nowRequests,
                  kind: PillKind.quiet,
                  onTap: onRequests,
                ),
                RoundIconButton(
                  icon: AppIcons.search,
                  label: strings.meetFind,
                  onTap: onFind,
                ),
              ],
            ),
          ),
        ),
        parts,
        const SizedBox(height: AppSpacing.medium),
      ],
    );
  }
}

/// List, Cards and Yours in a row, with the filter at the other end.
class PeopleParts extends StatelessWidget {
  const PeopleParts({
    required this.parts,
    required this.chosen,
    required this.onChoose,
    this.filters = 0,
    this.onFilter,
    this.onNavy = false,
    super.key,
  });

  final List<PeoplePart> parts;
  final PeoplePart chosen;
  final ValueChanged<PeoplePart> onChoose;

  /// How many parts of the filter are on.
  final int filters;

  /// Null leaves the filter out.
  final VoidCallback? onFilter;
  final bool onNavy;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final onFilter = this.onFilter;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenEdge),
      child: SizedBox(
        width: double.infinity,
        // Large text puts the filter on a line of its own.
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: AppSpacing.extraSmall,
          runSpacing: AppSpacing.small,
          children: [
            Semantics(
              container: true,
              explicitChildNodes: true,
              label: strings.meetViews,
              child: Wrap(
                // Close enough for one line on the smallest phones.
                spacing: AppSpacing.extraSmall,
                runSpacing: AppSpacing.small,
                children: [
                  for (final part in parts)
                    WordChip(
                      label: switch (part) {
                        PeoplePart.list => strings.meetList,
                        PeoplePart.cards => strings.meetCards,
                        PeoplePart.yours => strings.meetYours,
                      },
                      isChosen: part == chosen,
                      onPanel: onNavy,
                      onTap: () => onChoose(part),
                    ),
                ],
              ),
            ),
            if (onFilter != null)
              PillButton(
                label: filters == 0
                    ? strings.meetFilter
                    : strings.meetFilters(filters),
                kind: switch ((onNavy, filters)) {
                  (true, 0) => PillKind.onFeatureQuiet,
                  (true, _) => PillKind.onFeature,
                  (false, 0) => PillKind.quiet,
                  (false, _) => PillKind.primary,
                },
                onTap: onFilter,
              ),
          ],
        ),
      ),
    );
  }
}
