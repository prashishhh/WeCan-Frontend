import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/inputs/headline_field.dart';
import 'package:we_can/design_system/widgets/layout/ask_page.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/features/discovery/domain/now_intent.dart';
import 'package:we_can/features/discovery/domain/own_profile.dart';
import 'package:we_can/features/discovery/presentation/area/city_search.dart';
import 'package:we_can/features/discovery/presentation/profile/profile_controller.dart';
import 'package:we_can/features/discovery/presentation/profile/profile_part.dart';
import 'package:we_can/features/discovery/presentation/widgets/word_choices.dart';

/// Whether [answers] may be saved from the page of [question].
///
/// An empty answer is fine while nobody sees the profile, except where
/// [isStep] asks for one. A text is either long enough or not there.
bool canSaveAnswer(
  ProfileQuestion question,
  ProfileAnswers answers, {
  required bool isVisible,
  bool isStep = false,
}) {
  final mayBeEmpty = !isVisible && !isStep;
  return switch (question) {
    ProfileQuestion.intents => mayBeEmpty || answers.intents.isNotEmpty,
    ProfileQuestion.interests => mayBeEmpty || answers.interests.isNotEmpty,
    ProfileQuestion.area => answers.area != null,
    ProfileQuestion.about =>
      answers.bio.trim().isEmpty
          ? mayBeEmpty
          : answers.bio.trim().characters.length >= ProfileAnswers.shortestBio,
    ProfileQuestion.languages => true,
  };
}

/// One question of the profile. The page that shows it keeps the answer and
/// saves it; editing and finishing the profile share it.
class ProfileQuestionView extends StatelessWidget {
  const ProfileQuestionView({
    required this.question,
    required this.data,
    required this.answers,
    required this.bio,
    required this.onChanged,
    required this.onBack,
    required this.onDone,
    required this.buttonLabel,
    this.refusal,
    this.isBusy = false,
    this.isFirst = true,
    this.step,
    this.later,
    super.key,
  });

  final ProfileQuestion question;
  final ProfileData data;

  /// As they are on the page, saved or not.
  final ProfileAnswers answers;

  /// Holds the text while it is written.
  final TextEditingController bio;
  final ValueChanged<ProfileAnswers> onChanged;

  /// Why the backend refused what was written. Null once it changes.
  final AppException? refusal;
  final bool isBusy;
  final VoidCallback onBack;

  /// Whether the way out closes the page instead of leading back.
  final bool isFirst;
  final String? step;
  final ({String label, VoidCallback onTap})? later;
  final String buttonLabel;
  final VoidCallback onDone;

  bool get _isVisible => data.profile.isVisible;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final canSave =
        refusal == null &&
        canSaveAnswer(
          question,
          answers,
          isVisible: _isVisible,
          isStep: step != null,
        );
    final (title, hint, children) = switch (question) {
      ProfileQuestion.intents => _intents(strings),
      ProfileQuestion.interests => _interests(strings),
      ProfileQuestion.area => _area(strings),
      ProfileQuestion.about => _about(context, strings),
      ProfileQuestion.languages => _languages(strings),
    };
    return AskPage(
      // Each step begins at its own top.
      key: ValueKey(question),
      onBack: onBack,
      isStep: !isFirst,
      step: step,
      later: later,
      title: title,
      hint: hint,
      buttonLabel: buttonLabel,
      isBusy: isBusy,
      onDone: canSave ? onDone : null,
      children: children,
    );
  }

  (String?, Widget?, List<Widget>) _intents(AppLocalizations strings) => (
    strings.nowIntentsTitle,
    _isVisible && answers.intents.isEmpty
        ? AskHint(strings.profileChooseOne, tone: HintTone.strong)
        : AskHint(strings.profileIntentsHint),
    [
      for (final intent in NowIntent.values)
        BigWord(
          label: strings.nowIntent(intent.name),
          isChosen: answers.intents.contains(intent),
          onTap: () => onChanged(
            answers.copyWith(intents: turned(answers.intents, intent)),
          ),
        ),
    ],
  );

  (String?, Widget?, List<Widget>) _interests(AppLocalizations strings) => (
    strings.profileInterestsTitle,
    _isVisible && answers.interests.isEmpty
        ? AskHint(strings.profileChooseOne, tone: HintTone.strong)
        : _count(
            strings,
            answers.interests.length,
            ProfileAnswers.mostInterests,
          ),
    [
      WordChoices(
        choices: data.interests,
        chosen: answers.interests,
        most: ProfileAnswers.mostInterests,
        onChanged: (codes) => onChanged(answers.copyWith(interests: codes)),
      ),
    ],
  );

  (String?, Widget?, List<Widget>) _languages(AppLocalizations strings) => (
    strings.profileLanguagesTitle,
    _count(strings, answers.languages.length, ProfileAnswers.mostLanguages),
    [
      WordChoices(
        choices: data.languages,
        chosen: answers.languages,
        most: ProfileAnswers.mostLanguages,
        onChanged: (codes) => onChanged(answers.copyWith(languages: codes)),
      ),
    ],
  );

  static AskHint _count(AppLocalizations strings, int count, int most) =>
      count >= most
      ? AskHint(strings.profileChosenAll(most), tone: HintTone.strong)
      : AskHint(strings.profileChosen(count, most));

  (String?, Widget?, List<Widget>) _area(AppLocalizations strings) => (
    strings.profileCityTitle,
    AskHint(strings.profileCityHint),
    [
      CitySearch(
        chosen: answers.area,
        onChanged: (area) => onChanged(answers.copyWith(area: area)),
      ),
    ],
  );

  (String?, Widget?, List<Widget>) _about(
    BuildContext context,
    AppLocalizations strings,
  ) {
    final used = bio.text.characters.length;
    final missing =
        ProfileAnswers.shortestBio - bio.text.trim().characters.length;
    final secondary = AppPanelColors.of(context).secondary;
    return (
      step == null ? null : strings.profileHello,
      null,
      [
        PageInset(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.smallMedium,
            children: [
              if (step == null)
                Semantics(
                  header: true,
                  child: Text(
                    strings.profileAbout,
                    style: AppTypography.title3.style(secondary),
                  ),
                ),
              HeadlineField(
                controller: bio,
                label: strings.profileAbout,
                longest: ProfileAnswers.longestBio,
                enabled: !isBusy,
                autofocus: true,
                onChanged: () => onChanged(answers.copyWith(bio: bio.text)),
              ),
              if (refusal case final refusal?)
                AskHint(
                  refusal.code == 'contact_details_not_allowed'
                      ? strings.profileBioContact
                      : strings.profileBioWords,
                  tone: HintTone.bad,
                )
              else if (used > 0 && missing > 0)
                AskHint(strings.profileBioShort(missing))
              else
                AskHint(strings.profileAboutHint),
              if (used > 0)
                Text(
                  strings.nowNoteCount(used, ProfileAnswers.longestBio),
                  semanticsLabel: strings.applyCountLabel(
                    ProfileAnswers.longestBio - used,
                  ),
                  style: AppTypography.footnote.style(secondary),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
