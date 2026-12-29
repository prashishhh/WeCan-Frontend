import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/features/discovery/domain/contact.dart';
import 'package:we_can/features/discovery/domain/person_profile.dart';
import 'package:we_can/features/discovery/presentation/people/people_text.dart';
import 'package:we_can/features/discovery/presentation/plan/widgets/plan_tag.dart';
import 'package:we_can/features/discovery/presentation/profile/widgets/profile_fact.dart';

/// The words of somebody's profile, with what they wrote to the person when
/// a request waits.
class PersonSheet extends StatelessWidget {
  const PersonSheet({required this.profile, super.key});

  final PersonProfile profile;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final person = profile.person;
    final facts = [
      (strings.meetYouBothLike, person.sharedInterests.join(', ')),
      (
        strings.profileLookingFor,
        [for (final intent in person.intents) strings.nowIntent(intent.name)]
            .join(', '),
      ),
      (
        person.sharedInterests.isEmpty
            ? strings.profileInto
            : strings.meetAlsoInto,
        profile.otherInterests.join(', '),
      ),
      (strings.profileSpeaks, profile.languages.join(', ')),
      (strings.profileUsername, strings.profileAt(person.username)),
    ];
    return PageInset(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (person.contact == ContactState.connected) ...[
            PlanTag(strings.meetConnected, isOnNavy: false),
            const SizedBox(height: AppSpacing.small),
          ],
          Semantics(
            header: true,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  person.displayName,
                  textScaler: TextScaler.noScaling,
                  style: AppTypography.day.style(scheme.primary),
                ),
              ),
            ),
          ),
          Text(
            person.ageAndPlace(strings),
            style: AppTypography.title2.style(scheme.onSurface),
          ),
          const SizedBox(height: AppSpacing.smallMedium),
          if (profile.request case final request?) ...[
            _Introduction(
              title: strings.meetWouldLike(person.displayName),
              text: request.introduction,
            ),
            const SizedBox(height: AppSpacing.medium),
          ],
          if (profile.bio.isNotEmpty) ...[
            Text(
              profile.bio,
              style: AppTypography.body.style(
                AppPanelColors.of(context).secondary,
              ),
            ),
            const SizedBox(height: AppSpacing.small),
          ],
          for (final (label, value) in facts)
            if (value.isNotEmpty) ProfileFact(label: label, value: value),
          const SizedBox(height: AppSpacing.medium),
        ],
      ),
    );
  }
}

class _Introduction extends StatelessWidget {
  const _Introduction({required this.title, required this.text});

  final String title;

  /// Null when they wrote nothing.
  final String? text;

  @override
  Widget build(BuildContext context) {
    final colors = AppPanelColors.of(context);
    final text = this.text;
    final ink = Theme.of(context).colorScheme.onSurface;
    return MergeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.medium),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.extraSmall,
            children: [
              Text(
                title,
                style: text == null
                    ? AppTypography.title3.style(ink)
                    : AppTypography.subheadline.style(colors.secondary),
              ),
              if (text != null)
                Text(text, style: AppTypography.title3.style(ink)),
            ],
          ),
        ),
      ),
    );
  }
}
