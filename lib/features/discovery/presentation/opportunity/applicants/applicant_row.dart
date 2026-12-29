import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/pill_button.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/features/discovery/domain/opportunity_parts.dart';
import 'package:we_can/features/discovery/domain/opportunity_publisher.dart';
import 'package:we_can/features/discovery/presentation/widgets/letter_face.dart';

/// Somebody who applied: their face and the start of what they wrote. A tap
/// opens all of it.
class ApplicantRow extends StatelessWidget {
  const ApplicantRow({
    required this.applicant,
    required this.when,
    required this.onTap,
    this.onChat,
    super.key,
  });

  final Applicant applicant;

  /// Such as "20 minutes ago".
  final String when;
  final VoidCallback onTap;

  /// Opens the chat with somebody who was accepted.
  final VoidCallback? onChat;

  static const _face = 72.0;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final secondary = AppPanelColors.of(context).secondary;
    final introduction = applicant.introduction;
    final isWaiting = applicant.status == ApplicationStatus.pending;
    final onChat = this.onChat;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.extraLarge),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.medium,
        children: [
          // The words open the same, for screen readers.
          GestureDetector(
            onTap: onTap,
            excludeFromSemantics: true,
            child: LetterFace(
              photo: applicant.person.photo?.small,
              name: applicant.person.name,
              size: _face,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.smallMedium,
              children: [
                Pressable(
                  onTap: onTap,
                  radius: AppRadius.small,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: AppSpacing.minTapTarget,
                      minWidth: double.infinity,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: AppSpacing.extraSmall,
                      children: [
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: applicant.person.name,
                                style: AppTypography.title3
                                    .withWeight(FontWeight.w700)
                                    .style(scheme.onSurface),
                              ),
                              TextSpan(
                                text: '  $when',
                                style: AppTypography.footnote.style(secondary),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          introduction ?? strings.opportunityWordsGone,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.body.style(
                            isWaiting && introduction != null
                                ? scheme.onSurface
                                : secondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (onChat != null)
                  PillButton(
                    label: strings.opportunityOpenChat,
                    semanticLabel: strings.opportunityChatWith(
                      applicant.person.name,
                    ),
                    onTap: onChat,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
