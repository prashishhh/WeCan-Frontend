import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/round_icon_button.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/plan_maker.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';

/// Asks which kind of plan it will be, each as half of the page. A kind
/// that is switched off is left out, and one without any left today says
/// when the next is possible.
class KindStep extends StatelessWidget {
  const KindStep({
    required this.allowances,
    required this.unfinished,
    required this.text,
    required this.onKind,
    required this.onCarryOn,
    required this.onClose,
    super.key,
  });

  final PlanAllowances allowances;

  /// The title of a plan that was not finished, or null.
  final String? unfinished;
  final DiscoveryText text;
  final ValueChanged<PlanType> onKind;
  final VoidCallback onCarryOn;
  final VoidCallback onClose;

  /// Said only once it matters.
  static const _fewLeft = 2;
  static const _shortest = 200.0;
  static const _maxTitleScale = 1.3;

  @override
  Widget build(BuildContext context) {
    final strings = text.strings;
    final colors = AppPanelColors.of(context);
    final unfinished = this.unfinished;
    final kinds = [
      if (allowances.activities case final allowance?)
        (PlanType.activity, allowance),
      if (allowances.events case final allowance?) (PlanType.event, allowance),
    ];
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: colors.midnight,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _top(strings, colors),
              if (unfinished != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.smallMedium,
                    AppSpacing.small,
                    AppSpacing.smallMedium,
                    0,
                  ),
                  child: WeCanButton(
                    label: strings.makePlanCarryOn(unfinished),
                    kind: WeCanButtonKind.onFeatureQuiet,
                    onPressed: onCarryOn,
                  ),
                ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) {
                    final height =
                        (box.maxHeight -
                            AppSpacing.smallMedium * (kinds.length + 1)) /
                        kinds.length;
                    return ListView.separated(
                      padding: const EdgeInsets.all(AppSpacing.smallMedium),
                      itemCount: kinds.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.smallMedium),
                      itemBuilder: (context, index) => _card(
                        colors,
                        kinds[index],
                        height: height < _shortest ? _shortest : height,
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _top(AppLocalizations strings, AppPanelColors colors) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.medium,
      vertical: AppSpacing.extraSmall,
    ),
    child: Row(
      children: [
        RoundIconButton(
          icon: AppIcons.close,
          label: strings.close,
          onPhoto: true,
          onTap: onClose,
        ),
        Expanded(
          child: Semantics(
            header: true,
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: _maxTitleScale,
              child: Text(
                strings.makePlanTitle,
                textAlign: TextAlign.center,
                style: AppTypography.subheadline
                    .withWeight(FontWeight.w600)
                    .style(colors.onFeature),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.minTapTarget),
      ],
    ),
  );

  Widget _card(
    AppPanelColors colors,
    (PlanType, PlanAllowance) kind, {
    required double height,
  }) {
    final strings = text.strings;
    final (type, allowance) = kind;
    final isPossible = allowance.left > 0;
    final isActivity = type == PlanType.activity;
    final (fill, word) = !isPossible
        ? (colors.featureTrack, colors.onFeature.withValues(alpha: 0.7))
        : isActivity
        ? (colors.onFeature, colors.feature)
        : (colors.feature, colors.onFeature);
    final nextAt = allowance.nextAt;
    final body = isActivity
        ? strings.makePlanActivityBody
        : strings.makePlanEventBody;
    return Pressable(
      onTap: isPossible ? () => onKind(type) : null,
      radius: AppRadius.extraLarge,
      child: Container(
        constraints: BoxConstraints(minHeight: height),
        padding: const EdgeInsets.all(AppSpacing.large),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(AppRadius.extraLarge),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            MediaQuery.withClampedTextScaling(
              maxScaleFactor: _maxTitleScale,
              child: Text(
                isActivity ? strings.makePlanActivity : strings.makePlanEvent,
                style: AppTypography.display.style(word),
              ),
            ),
            const SizedBox(height: AppSpacing.extraSmall),
            Text(
              !isPossible && nextAt != null
                  ? strings.makePlanNextAt(text.dayAtTime(nextAt))
                  : isActivity
                  ? strings.makePlanActivitySize
                  : strings.makePlanEventSize,
              style: AppTypography.callout
                  .withWeight(FontWeight.w600)
                  .style(word),
            ),
            if (isPossible)
              Text(
                [
                  body,
                  if (allowance.needsCheck) strings.makePlanChecked,
                  if (allowance.left <= _fewLeft)
                    strings.makePlanLeft(allowance.left),
                ].join(isActivity ? ' · ' : ' '),
                style: AppTypography.subheadline.style(word),
              ),
          ],
        ),
      ),
    );
  }
}
