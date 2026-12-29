import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/community_form.dart';
import 'package:we_can/features/discovery/domain/community_terms.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/presentation/make_community/community_refusal.dart';
import 'package:we_can/features/discovery/presentation/make_community/widgets/option_card.dart';
import 'package:we_can/features/discovery/presentation/make_plan/widgets/plan_choices.dart';
import 'package:we_can/features/discovery/presentation/make_plan/widgets/plan_notice.dart';
import 'package:we_can/features/discovery/presentation/questions/note_field.dart';
import 'package:we_can/features/discovery/presentation/questions/question_title.dart';

/// The first question: the name, as large as others will read it, and the
/// kind.
class CommunityNameStep extends StatelessWidget {
  const CommunityNameStep({
    required this.form,
    required this.name,
    required this.categories,
    required this.refusal,
    required this.onChanged,
    this.onRetryCategories,
    super.key,
  });

  final CommunityForm form;
  final TextEditingController name;
  final List<Choice> categories;
  final CommunityRefusal? refusal;
  final ValueChanged<CommunityForm> onChanged;

  /// Loads the kinds again. Null unless that failed.
  final VoidCallback? onRetryCategories;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageInset(
          child: NoteField(
            controller: name,
            enabled: true,
            error: refusal.about('name'),
            onChanged: () => onChanged(form.copyWith(name: name.text)),
            hint: strings.makeCommunityName,
            help: strings.makeCommunityNameHelp,
            look: NoteLook.headline,
            limit: CommunityForm.longestName,
            isOneLine: true,
          ),
        ),
        if (onRetryCategories case final onRetry?) ...[
          PlanNotice(strings.homeFailedTitle),
          const SizedBox(height: AppSpacing.small),
          PageInset(
            child: WeCanButton(
              label: strings.tryAgain,
              kind: WeCanButtonKind.onFeatureQuiet,
              onPressed: onRetry,
            ),
          ),
        ] else
          PlanChoices<String?>(
            question: strings.makeCommunityKind,
            options: [for (final one in categories) (one.code, one.name)],
            chosen: form.category,
            onTap: (code) => onChanged(form.copyWith(category: code)),
          ),
        if (refusal.about('category') case final message?) PlanNotice(message),
      ],
    );
  }
}

/// The second question: what people do together, and the rules.
class CommunityWordsStep extends StatelessWidget {
  const CommunityWordsStep({
    required this.form,
    required this.description,
    required this.rules,
    required this.refusal,
    required this.onChanged,
    super.key,
  });

  final CommunityForm form;
  final TextEditingController description;
  final TextEditingController rules;
  final CommunityRefusal? refusal;
  final ValueChanged<CommunityForm> onChanged;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QuestionTitle(strings.makeCommunityWords),
        PageInset(
          child: NoteField(
            controller: description,
            enabled: true,
            error: refusal.about('description'),
            onChanged: () =>
                onChanged(form.copyWith(description: description.text)),
            hint: strings.makeCommunityWordsHint,
            help: strings.makeCommunityWordsHelp,
            look: NoteLook.words,
            limit: CommunityForm.longestDescription,
          ),
        ),
        const SizedBox(height: AppSpacing.medium),
        QuestionTitle(strings.makeCommunityRules),
        PageInset(
          child: NoteField(
            controller: rules,
            enabled: true,
            error: refusal.about('rules'),
            onChanged: () => onChanged(form.copyWith(rules: rules.text)),
            hint: strings.makeCommunityRulesHint,
            help: strings.makeCommunityRulesHelp,
            look: NoteLook.words,
            limit: CommunityForm.longestRules,
          ),
        ),
      ],
    );
  }
}

/// The third question: how far it reaches, and around which city.
class CommunityPlaceStep extends StatelessWidget {
  const CommunityPlaceStep({
    required this.form,
    required this.refusal,
    required this.onChanged,
    required this.onArea,
    super.key,
  });

  final CommunityForm form;
  final CommunityRefusal? refusal;
  final ValueChanged<CommunityForm> onChanged;
  final VoidCallback onArea;

  static const _maxCityScale = 1.4;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final colors = AppPanelColors.of(context);
    final city = form.area?.name;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PlanChoices<CommunityScope>(
          question: strings.makeCommunityPlace,
          options: [
            for (final scope in CommunityScope.values)
              (scope, strings.makeCommunityScope(scope.name)),
          ],
          chosen: form.scope,
          onTap: (scope) => onChanged(form.copyWith(scope: scope)),
        ),
        const SizedBox(height: AppSpacing.large),
        if (form.scope == CommunityScope.global)
          PageInset(
            child: Text(
              strings.makeCommunityGlobal,
              style: AppTypography.callout.style(colors.onFeatureSecondary),
            ),
          )
        else
          PageInset(
            child: Pressable(
              onTap: onArea,
              label: city == null
                  ? strings.makeCommunityChooseCity
                  : strings.makeCommunityChangeCity(city),
              radius: AppRadius.medium,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MediaQuery.withClampedTextScaling(
                    maxScaleFactor: _maxCityScale,
                    child: Text(
                      city ?? strings.makeCommunityChooseCity,
                      style: AppTypography.display.style(colors.onFeature),
                    ),
                  ),
                  Text(
                    strings.makeCommunityCity,
                    style: AppTypography.footnote.style(
                      colors.onFeatureSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (refusal case final refusal?) PlanNotice(refusal.message),
      ],
    );
  }
}

/// The last question: who sees it, and how people get in.
class CommunityWhoStep extends StatelessWidget {
  const CommunityWhoStep({
    required this.form,
    required this.refusal,
    required this.onChanged,
    super.key,
  });

  final CommunityForm form;
  final CommunityRefusal? refusal;
  final ValueChanged<CommunityForm> onChanged;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QuestionTitle(strings.makeCommunitySee),
        VisibilityChoices(
          chosen: form.visibility,
          onPanel: true,
          onTap: (one) => onChanged(form.copyWith(visibility: one)),
        ),
        PlanChoices<JoiningRule>(
          question: strings.makeCommunityJoin,
          options: [
            for (final rule in JoiningRule.values)
              (rule, strings.makeCommunityJoining(rule.name)),
          ],
          chosen: form.joining,
          onTap: (rule) => onChanged(form.copyWith(joining: rule)),
        ),
        if (refusal case final refusal?) PlanNotice(refusal.message),
      ],
    );
  }
}

extension on CommunityRefusal? {
  /// What is wrong with the answer called [field].
  String? about(String field) => this?.field == field ? this?.message : null;
}
