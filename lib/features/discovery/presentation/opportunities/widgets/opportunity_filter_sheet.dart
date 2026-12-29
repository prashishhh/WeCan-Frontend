import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/inputs/word_chip.dart';
import 'package:we_can/design_system/widgets/layout/app_sheet.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/opportunity_filter.dart';
import 'package:we_can/features/discovery/domain/opportunity_parts.dart';
import 'package:we_can/features/discovery/presentation/opportunities/opportunity_choices.dart';

/// Asks what to narrow the list to, starting from [chosen]. Null when closed
/// without a choice.
Future<OpportunityFilter?> showOpportunityFilter(
  BuildContext context, {
  required OpportunityFilter chosen,
}) => showAppSheet<OpportunityFilter>(
  context,
  builder: (context) => OpportunityFilterSheet(chosen: chosen),
);

class OpportunityFilterSheet extends ConsumerStatefulWidget {
  const OpportunityFilterSheet({required this.chosen, super.key});

  final OpportunityFilter chosen;

  @override
  ConsumerState<OpportunityFilterSheet> createState() =>
      _OpportunityFilterSheetState();
}

class _OpportunityFilterSheetState
    extends ConsumerState<OpportunityFilterSheet> {
  /// Shown before the person asks for all of them.
  static const _firstSkills = 5;

  late OpportunityFilter _filter = widget.chosen;
  var _showsAllSkills = false;

  void _change(OpportunityFilter filter) => setState(() => _filter = filter);

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final categories =
        ref.watch(opportunityCategoriesProvider).value ?? const <Choice>[];
    final skills =
        ref.watch(opportunitySkillsProvider).value ?? const <Choice>[];
    final isShort = !_showsAllSkills && skills.length > _firstSkills;
    return SheetBody(
      title: strings.opportunitiesFilter,
      children: [
        // The lists are a help. Without them the place can still be chosen.
        if (categories.isNotEmpty)
          _part(strings.opportunityKind, [
            for (final one in categories)
              _chip(
                one.name,
                isChosen: _filter.categories.contains(one.code),
                onTap: () => _change(_filter.toggleCategory(one.code)),
              ),
          ]),
        _part(strings.opportunitiesFilterWhere, [
          for (final (value, label) in [
            (null, strings.opportunityAnywhere),
            for (final one in const [
              WorkArrangement.inPerson,
              WorkArrangement.remote,
            ])
              (one, strings.opportunityArrangement(one.name)),
          ])
            _chip(
              label,
              isChosen: _filter.arrangement == value,
              onTap: () => _change(_filter.withArrangement(value)),
            ),
        ]),
        if (skills.isNotEmpty)
          _part(strings.opportunitiesGoodAt, [
            for (final (index, one) in skills.indexed)
              if (!isShort ||
                  index < _firstSkills ||
                  _filter.skills.contains(one.code))
                _chip(
                  one.name,
                  isChosen: _filter.skills.contains(one.code),
                  onTap: () => _change(_filter.toggleSkill(one.code)),
                ),
            if (isShort)
              _chip(
                strings.opportunitiesAllSkills(skills.length),
                isChosen: false,
                onTap: () => setState(() => _showsAllSkills = true),
              ),
          ]),
        WeCanButton(
          label: strings.opportunitiesShow,
          onPressed: () => Navigator.of(context).pop(_filter),
        ),
        const SizedBox(height: AppSpacing.small),
        WeCanButton(
          label: strings.opportunitiesClear,
          kind: WeCanButtonKind.tonal,
          onPressed: () => Navigator.of(context).pop(OpportunityFilter.none),
        ),
      ],
    );
  }

  Widget _chip(
    String label, {
    required bool isChosen,
    required VoidCallback onTap,
  }) => WordChip(label: label, isChosen: isChosen, onSheet: true, onTap: onTap);

  Widget _part(String title, List<Widget> chips) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.large),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.small,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: AppTypography.title3.style(
              Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
        Wrap(spacing: AppSpacing.small, children: chips),
      ],
    ),
  );
}
