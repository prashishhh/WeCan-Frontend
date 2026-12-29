import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/round_icon_button.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/layout/app_sheet.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/features/discovery/domain/opportunity_publisher.dart';
import 'package:we_can/features/discovery/presentation/opportunity/widgets/letter_parts.dart';
import 'package:we_can/features/discovery/presentation/widgets/letter_face.dart';

/// What to do about somebody who applied.
enum ApplicantChoice { profile, more, accept, decline, chat }

/// Everything somebody wrote to apply, with what can be done about it. Null
/// when closed.
Future<ApplicantChoice?> showApplicantSheet(
  BuildContext context, {
  required Applicant applicant,
  required bool canAnswer,
}) => showAppSheet<ApplicantChoice>(
  context,
  builder: (context) =>
      ApplicantSheet(applicant: applicant, canAnswer: canAnswer),
);

class ApplicantSheet extends StatelessWidget {
  const ApplicantSheet({
    required this.applicant,
    required this.canAnswer,
    super.key,
  });

  final Applicant applicant;

  /// Whether they wait, and it is not too late for an answer.
  final bool canAnswer;

  static const _face = 88.0;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final person = applicant.person;
    final introduction = applicant.introduction;
    void choose(ApplicantChoice choice) => Navigator.of(context).pop(choice);
    return SheetScroll(
      children: [
        Row(
          spacing: AppSpacing.medium,
          children: [
            LetterFace(
              photo: person.photo?.small,
              name: person.name,
              size: _face,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      person.name,
                      style: AppTypography.title1
                          .withWeight(FontWeight.w700)
                          .style(scheme.onSurface),
                    ),
                  ),
                  if (person.username != null)
                    Pressable(
                      onTap: () => choose(ApplicantChoice.profile),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minHeight: AppSpacing.minTapTarget,
                        ),
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          widthFactor: 1,
                          heightFactor: 1,
                          child: Text(
                            strings.opportunitySeeProfile,
                            style: AppTypography.subheadline
                                .withWeight(FontWeight.w600)
                                .style(scheme.primary),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            RoundIconButton(
              icon: AppIcons.more,
              label: strings.opportunityMoreAbout(person.name),
              onTap: () => choose(ApplicantChoice.more),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.medium),
        Text(
          introduction ?? strings.opportunityWordsGone,
          style: introduction == null
              ? AppTypography.body.style(AppPanelColors.of(context).secondary)
              : AppTypography.title3
                    .withWeight(FontWeight.w700)
                    .style(scheme.onSurface),
        ),
        const SizedBox(height: AppSpacing.large),
        if (canAnswer) ...[
          WeCanButton(
            label: strings.opportunityAccept,
            onPressed: () => choose(ApplicantChoice.accept),
          ),
          const SizedBox(height: AppSpacing.small),
          WeCanButton(
            label: strings.opportunityDecline,
            kind: WeCanButtonKind.tonal,
            onPressed: () => choose(ApplicantChoice.decline),
          ),
          const SizedBox(height: AppSpacing.smallMedium),
          LetterTip(strings.opportunityAcceptNote(person.name)),
        ] else if (applicant.conversationId != null)
          WeCanButton(
            label: strings.opportunityOpenChat,
            onPressed: () => choose(ApplicantChoice.chat),
          )
        else
          WeCanButton(
            label: strings.close,
            kind: WeCanButtonKind.tonal,
            onPressed: () => Navigator.of(context).pop(),
          ),
      ],
    );
  }
}
