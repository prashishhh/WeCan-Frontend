import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/inputs/word_chip.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/opportunity_form.dart';
import 'package:we_can/features/discovery/presentation/make_opportunity/widgets/step_words.dart';
import 'package:we_can/features/discovery/presentation/make_plan/widgets/plan_notice.dart';
import 'package:we_can/features/discovery/presentation/opportunities/opportunity_choices.dart';
import 'package:we_can/features/discovery/presentation/questions/question_layout.dart';

/// All skills to choose from, with the chosen ones first.
class SkillsPage extends ConsumerStatefulWidget {
  const SkillsPage({
    required this.chosen,
    required this.onChanged,
    required this.onDone,
    super.key,
  });

  final List<Choice> chosen;
  final ValueChanged<List<Choice>> onChanged;
  final VoidCallback onDone;

  @override
  ConsumerState<SkillsPage> createState() => _SkillsPageState();
}

class _SkillsPageState extends ConsumerState<SkillsPage> {
  static const _icon = 20.0;

  var _search = '';

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final skills = ref.watch(opportunitySkillsProvider);
    final chosen = widget.chosen;
    final codes = {for (final one in chosen) one.code};
    final wanted = _search.trim().toLowerCase();
    final others = [
      for (final one in skills.value ?? const <Choice>[])
        if (!codes.contains(one.code) &&
            one.name.toLowerCase().contains(wanted))
          one,
    ];
    final canAdd = chosen.length < OpportunityLimits.skills;
    return QuestionLayout(
      isFirst: false,
      title: strings.opportunitySkills,
      onBack: widget.onDone,
      nextLabel: strings.opportunitySkillsDone(chosen.length),
      onNext: widget.onDone,
      children: [
        PageInset(child: _field(strings)),
        const SizedBox(height: AppSpacing.large),
        if (chosen.isNotEmpty) ...[
          _chips([
            for (final one in chosen)
              WordChip(
                label: one.name,
                isChosen: true,
                onPanel: true,
                onTap: () => widget.onChanged([
                  for (final other in chosen)
                    if (other.code != one.code) other,
                ]),
              ),
          ]),
          const SizedBox(height: AppSpacing.large),
        ],
        if (skills.hasError && !skills.isLoading) ...[
          PlanNotice(strings.homeFailedTitle),
          const SizedBox(height: AppSpacing.small),
          PageInset(
            child: WeCanButton(
              label: strings.tryAgain,
              kind: WeCanButtonKind.onFeatureQuiet,
              onPressed: () => ref.invalidate(opportunitySkillsProvider),
            ),
          ),
        ] else if (skills.hasValue && others.isEmpty)
          StepHelp(strings.opportunitySkillsNone)
        else
          _chips([
            for (final one in others)
              WordChip(
                label: one.name,
                isChosen: false,
                onPanel: true,
                onTap: canAdd ? () => widget.onChanged([...chosen, one]) : null,
              ),
          ]),
        if (!canAdd) ...[
          const SizedBox(height: AppSpacing.medium),
          StepHelp(strings.opportunityGoodAtHelp),
        ],
      ],
    );
  }

  Widget _chips(List<Widget> chips) => PageInset(
    child: Wrap(
      spacing: AppSpacing.small,
      runSpacing: AppSpacing.small,
      children: chips,
    ),
  );

  Widget _field(AppLocalizations strings) {
    final colors = AppPanelColors.of(context);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.extraLarge),
      borderSide: BorderSide.none,
    );
    return TextField(
      onChanged: (value) => setState(() => _search = value),
      autocorrect: false,
      keyboardAppearance: Brightness.dark,
      textInputAction: TextInputAction.search,
      cursorColor: colors.onFeature,
      style: AppTypography.body.style(colors.onFeature),
      decoration: InputDecoration(
        hintText: strings.opportunitySkillSearch,
        hintStyle: AppTypography.body.style(colors.onFeatureSecondary),
        prefixIcon: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(
              start: AppSpacing.mediumLarge,
              end: AppSpacing.small,
            ),
            child: AppIcon(
              AppIcons.search,
              size: _icon,
              color: colors.onFeature,
            ),
          ),
        ),
        filled: true,
        fillColor: colors.featureTrack,
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: BorderSide(color: colors.onFeature, width: 2),
        ),
      ),
    );
  }
}
