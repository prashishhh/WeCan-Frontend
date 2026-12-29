import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/features/discovery/presentation/plan/widgets/plan_tag.dart';
import 'package:we_can/features/discovery/presentation/profile/profile_controller.dart';
import 'package:we_can/features/discovery/presentation/profile/profile_part.dart';
import 'package:we_can/features/discovery/presentation/profile/profile_words.dart';
import 'package:we_can/features/discovery/presentation/profile/widgets/profile_fact.dart';

/// The words of the person's own profile, as others read them. What is
/// missing says "Add" and leads to its question.
class ProfileSheet extends StatelessWidget {
  const ProfileSheet({
    required this.data,
    required this.onOpen,
    this.isLead = true,
    super.key,
  });

  final ProfileData data;
  final ValueChanged<ProfilePart> onOpen;

  /// Whether the name is the largest thing on the page. It is not when
  /// words on navy above it say what to do.
  final bool isLead;

  static const _maxScale = 1.4;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final secondary = AppPanelColors.of(context).secondary;
    final answers = data.answers;
    final city = answers.area?.name;
    final facts = [
      (
        strings.profileAbout,
        // The words themselves stand above.
        answers.bio.isEmpty ? '' : null,
        ProfileQuestion.about,
      ),
      (
        strings.profileLookingFor,
        data.intentsText(strings),
        ProfileQuestion.intents,
      ),
      (strings.profileInto, data.interestsText, ProfileQuestion.interests),
      (strings.profileCity, city == null ? '' : null, ProfileQuestion.area),
      (
        strings.profileSpeaks,
        // Nobody has to say this.
        answers.languages.isEmpty ? null : data.languagesText,
        ProfileQuestion.languages,
      ),
    ];
    return PageInset(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (data.standing == ProfileStanding.hidden) ...[
            PlanTag(strings.profileHidden, isOnNavy: false),
            const SizedBox(height: AppSpacing.small),
          ],
          Semantics(
            header: true,
            child: isLead
                ? Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        data.names.displayName,
                        textScaler: TextScaler.noScaling,
                        style: AppTypography.day.style(scheme.primary),
                      ),
                    ),
                  )
                : MediaQuery.withClampedTextScaling(
                    maxScaleFactor: _maxScale,
                    child: Text(
                      data.names.displayName,
                      style: AppTypography.display.style(scheme.primary),
                    ),
                  ),
          ),
          if (city != null)
            Text(
              answers.showsAge
                  ? strings.profileAgeCity(data.profile.age, city)
                  : city,
              style: AppTypography.title2.style(scheme.onSurface),
            ),
          const SizedBox(height: AppSpacing.smallMedium),
          if (data.standing == ProfileStanding.checking) ...[
            _Note(
              title: strings.profileChecking,
              body: strings.profileCheckingBody,
            ),
            const SizedBox(height: AppSpacing.medium),
          ],
          if (answers.bio.isNotEmpty) ...[
            Text(answers.bio, style: AppTypography.body.style(secondary)),
            const SizedBox(height: AppSpacing.small),
          ],
          for (final (label, value, question) in facts)
            if (value != null)
              ProfileFact(
                label: label,
                value: value,
                onAdd: value.isEmpty
                    ? () => onOpen(QuestionPart(question))
                    : null,
              ),
          ProfileFact(
            label: strings.profileUsername,
            value: strings.profileAt(data.names.username),
          ),
          const SizedBox(height: AppSpacing.medium),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final colors = AppPanelColors.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.medium),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTypography.callout
                .withWeight(FontWeight.w600)
                .style(Theme.of(context).colorScheme.onSurface),
          ),
          Text(body, style: AppTypography.subheadline.style(colors.secondary)),
        ],
      ),
    );
  }
}
