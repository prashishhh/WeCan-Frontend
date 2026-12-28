import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/time/nepal_time.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/round_icon_button.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/design_system/widgets/media/avatar.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/plan_form.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/questions/question_layout.dart';

/// The plan as others will see it, before anybody does.
class PlanPreview extends StatelessWidget {
  const PlanPreview({
    required this.form,
    required this.ownPhoto,
    required this.text,
    required this.isBusy,
    required this.onPublish,
    required this.onSave,
    required this.onBack,
    super.key,
  });

  final PlanForm form;
  final String? ownPhoto;
  final DiscoveryText text;
  final bool isBusy;
  final VoidCallback onPublish;
  final VoidCallback onSave;
  final VoidCallback onBack;

  static const _face = 36.0;
  static const _maxDayScale = 1.3;

  @override
  Widget build(BuildContext context) {
    final strings = text.strings;
    final colors = AppPanelColors.of(context);
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: colors.midnight,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.medium,
                    vertical: AppSpacing.extraSmall,
                  ),
                  child: RoundIconButton(
                    icon: AppIcons.back,
                    label: strings.backLabel,
                    onPhoto: true,
                    onTap: onBack,
                  ),
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) => SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: box.maxHeight),
                      child: QuestionInset(child: _plan(colors)),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.medium,
                ),
                child: QuestionInset(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpacing.small,
                    children: [
                      WeCanButton(
                        label: strings.makePlanPublish,
                        kind: WeCanButtonKind.onFeature,
                        loading: isBusy,
                        onPressed: onPublish,
                      ),
                      WeCanButton(
                        label: strings.makePlanSave,
                        kind: WeCanButtonKind.onFeatureQuiet,
                        onPressed: isBusy ? null : onSave,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _plan(AppPanelColors colors) {
    final strings = text.strings;
    final isActivity = form.type == PlanType.activity;
    final isOneDay =
        NepalTime.dayOf(form.startsAt) == NepalTime.dayOf(form.endsAt);
    final cost = form.costNote.trim();
    Widget words(String words, AppTextStyle type, {bool isQuiet = false}) =>
        Text(
          words,
          textAlign: TextAlign.center,
          style: type.style(
            isQuiet ? colors.onFeatureSecondary : colors.onFeature,
          ),
        );
    final strong = AppTypography.callout.withWeight(FontWeight.w600);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.medium,
            vertical: AppSpacing.small,
          ),
          decoration: BoxDecoration(
            color: colors.onFeature,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
          child: Text(
            strings.makePlanPreview,
            style: AppTypography.subheadline
                .withWeight(FontWeight.w600)
                .style(colors.feature),
          ),
        ),
        const SizedBox(height: AppSpacing.medium),
        MediaQuery.withClampedTextScaling(
          maxScaleFactor: _maxDayScale,
          child: Column(
            children: [
              words(text.shortWeekday(form.startsAt), AppTypography.title3),
              words(text.dayNumber(form.startsAt), AppTypography.dial),
              words(form.title.trim(), AppTypography.largeTitle),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.extraSmall),
        words(
          strings.makePlanTimes(
            '${text.date(form.startsAt)}, ${text.time(form.startsAt)}',
            isOneDay
                ? text.time(form.endsAt)
                : '${text.date(form.endsAt)}, ${text.time(form.endsAt)}',
          ),
          strong,
        ),
        const SizedBox(height: AppSpacing.medium),
        words(form.description.trim(), AppTypography.callout, isQuiet: true),
        const SizedBox(height: AppSpacing.medium),
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.small,
          children: [
            ExcludeSemantics(
              child: Avatar(photo: ownPhoto, size: _face),
            ),
            Flexible(
              child: words(
                isActivity
                    ? strings.makePlanHosted(form.capacity - 1)
                    : strings.makePlanOrganized(form.capacity),
                AppTypography.callout,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.mediumLarge),
        words(strings.makePlanWhere, AppTypography.footnote, isQuiet: true),
        words(_where(), strong),
        if (isActivity && cost.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.smallMedium),
          words(
            strings.makePlanCostTitle,
            AppTypography.footnote,
            isQuiet: true,
          ),
          words(cost, strong),
        ],
        const SizedBox(height: AppSpacing.medium),
      ],
    );
  }

  String _where() {
    final strings = text.strings;
    final area = form.area?.name ?? '';
    final place = form.placeText.trim();
    if (form.type == PlanType.event) {
      return [
        if (place.isNotEmpty) '$place, $area',
        if (form.onlineLink.trim().isNotEmpty) strings.makePlanOnline,
      ].join(' · ');
    }
    if (place.isEmpty) return strings.makePlanPlaceLaterShown(area);
    return form.isPlacePublic
        ? '$place, $area'
        : strings.makePlanPlaceHidden(area);
  }
}
