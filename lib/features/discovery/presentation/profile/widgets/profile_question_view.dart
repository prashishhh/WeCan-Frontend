import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/inputs/headline_field.dart';
import 'package:we_can/design_system/widgets/inputs/search_field.dart';
import 'package:we_can/design_system/widgets/inputs/word_chip.dart';
import 'package:we_can/design_system/widgets/layout/ask_page.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/now_intent.dart';
import 'package:we_can/features/discovery/domain/own_profile.dart';
import 'package:we_can/features/discovery/presentation/area/area_search_controller.dart';
import 'package:we_can/features/discovery/presentation/profile/profile_controller.dart';
import 'package:we_can/features/discovery/presentation/profile/profile_part.dart';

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
        _BigWord(
          label: strings.nowIntent(intent.name),
          isChosen: answers.intents.contains(intent),
          onTap: () => onChanged(
            answers.copyWith(intents: _turned(answers.intents, intent)),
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
      _Words(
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
      _Words(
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
      _Cities(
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

/// [all] with [one] taken out if it is in there, and put in if not.
Set<T> _turned<T>(Set<T> all, T one) =>
    all.contains(one) ? all.difference({one}) : {...all, one};

/// One choice as a large word across the page.
class _BigWord extends StatelessWidget {
  const _BigWord({
    required this.label,
    required this.isChosen,
    required this.onTap,
  });

  final String label;
  final bool isChosen;
  final VoidCallback onTap;

  static const _check = 26.0;
  static const _maxScale = 1.4;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Pressable(
      onTap: () {
        AppHaptics.selection();
        onTap();
      },
      selected: isChosen,
      child: PageInset(
        child: Container(
          constraints: const BoxConstraints(
            minHeight: AppSpacing.minTapTarget + AppSpacing.small,
          ),
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: _maxScale,
            child: Row(
              spacing: AppSpacing.small,
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: AppTypography.title1
                        .withWeight(FontWeight.w700)
                        .style(
                          isChosen
                              ? primary
                              : AppPanelColors.of(context).secondary,
                        ),
                  ),
                ),
                if (isChosen)
                  AppIcon(AppIcons.check, size: _check, color: primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Words that can be chosen together, up to a number.
class _Words extends StatelessWidget {
  const _Words({
    required this.choices,
    required this.chosen,
    required this.most,
    required this.onChanged,
  });

  final List<Choice> choices;
  final Set<String> chosen;
  final int most;
  final ValueChanged<Set<String>> onChanged;

  @override
  Widget build(BuildContext context) => PageInset(
    child: Wrap(
      spacing: AppSpacing.small,
      runSpacing: AppSpacing.small,
      children: [
        for (final one in choices)
          WordChip(
            key: ValueKey(one.code),
            label: one.name,
            isChosen: chosen.contains(one.code),
            isTall: true,
            onTap: chosen.length >= most && !chosen.contains(one.code)
                ? null
                : () => onChanged(_turned(chosen, one.code)),
          ),
      ],
    ),
  );
}

/// Finds a city or municipality by its name. The app never asks where the
/// phone is.
class _Cities extends ConsumerStatefulWidget {
  const _Cities({required this.chosen, required this.onChanged});

  final Area? chosen;
  final ValueChanged<Area> onChanged;

  @override
  ConsumerState<_Cities> createState() => _CitiesState();
}

class _CitiesState extends ConsumerState<_Cities> {
  static const _longestQuery = 50;

  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final chosen = widget.chosen;
    final found = ref.watch(areaSearchProvider(_query.text));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageInset(
          child: SearchField(
            controller: _query,
            label: strings.areaSearchLabel,
            hint: strings.areaSearchLabel,
            clearLabel: strings.searchClear,
            longest: _longestQuery,
            onChanged: (_) => setState(() {}),
          ),
        ),
        const SizedBox(height: AppSpacing.medium),
        ...switch (found) {
          AsyncData(value: final areas?) when areas.isEmpty => [
            PageInset(child: AskHint(strings.areaNone, tone: HintTone.strong)),
          ],
          AsyncData(value: final areas?) => [
            for (final area in areas)
              _City(
                area: area,
                isChosen: area == chosen,
                onTap: () => widget.onChanged(area),
              ),
          ],
          AsyncError() => [
            PageInset(
              child: AskHint(strings.areaFailed, tone: HintTone.strong),
            ),
          ],
          AsyncLoading() => const [
            Center(child: CircularProgressIndicator.adaptive()),
          ],
          _ => [
            if (chosen != null)
              _City(area: chosen, isChosen: true, onTap: () {}),
          ],
        },
      ],
    );
  }
}

class _City extends StatelessWidget {
  const _City({
    required this.area,
    required this.isChosen,
    required this.onTap,
  });

  final Area area;
  final bool isChosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final province = area.province;
    return Pressable(
      onTap: () {
        AppHaptics.selection();
        onTap();
      },
      selected: isChosen,
      child: PageInset(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.small),
          child: Row(
            spacing: AppSpacing.small,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      area.name,
                      style: AppTypography.title2.style(
                        isChosen ? scheme.primary : scheme.onSurface,
                      ),
                    ),
                    Text(
                      province == null
                          ? area.district
                          : AppLocalizations.of(context)
                                .profileAreaDetail(area.district, province),
                      style: AppTypography.subheadline.style(
                        AppPanelColors.of(context).secondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (isChosen) AppIcon(AppIcons.check, color: scheme.primary),
            ],
          ),
        ),
      ),
    );
  }
}
