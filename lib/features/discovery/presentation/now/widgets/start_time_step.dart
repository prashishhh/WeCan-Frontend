import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/inputs/time_dial.dart';
import 'package:we_can/design_system/widgets/inputs/word_chip.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/features/discovery/domain/now_choices.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/now/now_words.dart';
import 'package:we_can/features/discovery/presentation/questions/question_layout.dart';
import 'package:we_can/features/discovery/presentation/questions/question_title.dart';

/// The second step of "I'm free": for how long, and who may know. It asks
/// for a city or municipality, never for a position.
class StartTimeStep extends StatelessWidget {
  const StartTimeStep({
    required this.minutes,
    required this.audience,
    required this.areaName,
    required this.now,
    required this.text,
    required this.onMinutes,
    required this.onAudience,
    required this.onArea,
    required this.onBack,
    required this.onNext,
    super.key,
  });

  final int minutes;
  final NowAudience audience;

  /// Null when the profile has none and none was chosen.
  final String? areaName;
  final DateTime now;
  final DiscoveryText text;
  final ValueChanged<int> onMinutes;
  final ValueChanged<NowAudience> onAudience;
  final VoidCallback onArea;
  final VoidCallback onBack;
  final VoidCallback onNext;

  static const _chevron = 20.0;

  /// Large enough to turn with a finger, and smaller on a short phone.
  static double _dialSize(BuildContext context) =>
      (MediaQuery.sizeOf(context).height * 0.3).clamp(176.0, 256.0);

  @override
  Widget build(BuildContext context) {
    final strings = text.strings;
    final colors = AppPanelColors.of(context);
    final quiet = AppTypography.footnote.style(colors.onFeatureSecondary);
    final area = areaName ?? strings.nowYourCity;
    String describe(int minutes) => nowLengthText(minutes, strings);
    return QuestionLayout(
      isFirst: false,
      onBack: onBack,
      onNext: onNext,
      children: [
        Center(
          child: TimeDial(
            stops: NowChoices.lengths,
            value: minutes,
            size: _dialSize(context),
            label: strings.nowDialLabel,
            describe: describe,
            onChanged: onMinutes,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.smallMedium),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      describe(minutes),
                      style: AppTypography.dial.style(colors.onFeature),
                    ),
                    Text(
                      strings.nowUntilShort(
                        text.time(now.add(Duration(minutes: minutes))),
                      ),
                      style: AppTypography.callout.style(
                        colors.onFeatureSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        QuestionTitle(strings.nowAudienceTitle),
        PageInset(
          child: Wrap(
            spacing: AppSpacing.small,
            runSpacing: AppSpacing.small,
            children: [
              for (final (value, label) in [
                (NowAudience.nearby, strings.nowAudienceNearby),
                (NowAudience.connections, strings.nowAudienceConnections),
              ])
                WordChip(
                  label: label,
                  isChosen: value == audience,
                  onPanel: true,
                  onTap: () => onAudience(value),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.small),
        PageInset(child: Text(strings.nowAudienceHelp(area), style: quiet)),
        const SizedBox(height: AppSpacing.medium),
        PageInset(
          child: Pressable(
            onTap: onArea,
            radius: AppRadius.medium,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSpacing.minTapTarget,
              ),
              child: Row(
                spacing: AppSpacing.small,
                children: [
                  Text(
                    strings.nowArea,
                    style: AppTypography.title3.style(colors.onFeature),
                  ),
                  Expanded(
                    child: Text(
                      areaName ?? strings.areaTitle,
                      textAlign: TextAlign.end,
                      style: AppTypography.headline.style(colors.onFeature),
                    ),
                  ),
                  AppIcon(
                    AppIcons.chevronDown,
                    size: _chevron,
                    color: colors.onFeatureSecondary,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
