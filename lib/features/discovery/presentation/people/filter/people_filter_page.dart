import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/inputs/word_chip.dart';
import 'package:we_can/design_system/widgets/layout/ask_page.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/now_intent.dart';
import 'package:we_can/features/discovery/domain/people_filter.dart';
import 'package:we_can/features/discovery/presentation/area/city_search.dart';
import 'package:we_can/features/discovery/presentation/people/filter/age_choice.dart';
import 'package:we_can/features/discovery/presentation/people/people_controllers.dart';
import 'package:we_can/features/discovery/presentation/profile/profile_controller.dart';
import 'package:we_can/features/discovery/presentation/widgets/word_choices.dart';

/// Whom the person would like to meet. Nothing changes in the list before
/// "Show people".
class PeopleFilterPage extends ConsumerStatefulWidget {
  const PeopleFilterPage({required this.onClose, super.key});

  final VoidCallback onClose;

  @override
  ConsumerState<PeopleFilterPage> createState() => _PeopleFilterPageState();
}

/// The parts of the filter that need a page of their own.
enum _Part { interests, city, age, languages }

class _PeopleFilterPageState extends ConsumerState<PeopleFilterPage> {
  late var _filter = ref.read(peopleFilterProvider);

  /// The page that is open, and what it holds until it is done.
  _Part? _part;
  late var _draft = _filter;
  var _showsAllIntents = false;

  /// Offered before "All seven".
  static const _firstIntents = 4;

  AppLocalizations get _strings => AppLocalizations.of(context);

  void _change(PeopleFilter filter) => setState(() => _filter = filter);

  void _open(_Part part) => setState(() {
    _part = part;
    _draft = _filter;
  });

  void _leavePart({PeopleFilter? kept}) => setState(() {
    _filter = kept ?? _filter;
    _part = null;
  });

  void _show() {
    ref.read(peopleFilterProvider.notifier).use(_filter);
    widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    final part = _part;
    return PopScope(
      canPop: part == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leavePart();
      },
      child: part == null ? _overview() : _partPage(part),
    );
  }

  Widget _overview() {
    final strings = _strings;
    // The names of the codes, and what the person is into, come with their
    // own profile. Without it these parts wait.
    final profile = ref.watch(profileControllerProvider).value;
    final area = _filter.area;
    final ages = _filter.ages;
    final intents = NowIntent.values.take(
      _showsAllIntents ||
              _filter.intents.any((one) => one.index >= _firstIntents)
          ? NowIntent.values.length
          : _firstIntents,
    );
    return AskPage(
      onBack: widget.onClose,
      title: strings.meetWho,
      buttonLabel: strings.meetShow,
      onDone: _show,
      children: [
        _Group(
          title: strings.profileLookingFor,
          children: [
            for (final intent in intents)
              WordChip(
                label: strings.nowIntent(intent.name),
                isChosen: _filter.intents.contains(intent),
                onTap: () => _change(
                  _filter.copyWith(intents: turned(_filter.intents, intent)),
                ),
              ),
            if (intents.length < NowIntent.values.length)
              WordChip(
                label: strings.meetAllIntents,
                isChosen: false,
                onTap: () => setState(() => _showsAllIntents = true),
              ),
          ],
        ),
        if (profile != null)
          _Group(
            title: strings.factInterests,
            children: [
              for (final one in _named(profile.interests, {
                ...profile.answers.interests,
                ..._filter.interests,
              }))
                WordChip(
                  label: one.name,
                  isChosen: _filter.interests.contains(one.code),
                  onTap:
                      _filter.interests.length >= PeopleFilter.mostInterests &&
                          !_filter.interests.contains(one.code)
                      ? null
                      : () => _change(
                          _filter.copyWith(
                            interests: turned(_filter.interests, one.code),
                          ),
                        ),
                ),
              _more(strings.meetChooseMore, _Part.interests),
            ],
          ),
        _Group(
          title: strings.profileCity,
          children: [
            WordChip(
              label: strings.meetAllOfNepal,
              isChosen: area == null,
              onTap: () => _change(_filter.copyWith(area: () => null)),
            ),
            WordChip(
              label: area?.name ?? strings.meetChooseCity,
              isChosen: area != null,
              onTap: () => _open(_Part.city),
            ),
          ],
        ),
        _Group(
          title: strings.meetAge,
          children: [
            WordChip(
              label: strings.meetAnyAge,
              isChosen: ages == null,
              onTap: () => _change(_filter.copyWith(ages: () => null)),
            ),
            WordChip(
              label: ages == null
                  ? strings.meetChoose
                  : strings.meetAgeRange(ages.from, ages.to),
              isChosen: ages != null,
              onTap: () => _open(_Part.age),
            ),
          ],
        ),
        if (profile != null)
          _Group(
            title: strings.factLanguages,
            children: [
              WordChip(
                label: strings.meetAnyLanguage,
                isChosen: _filter.languages.isEmpty,
                onTap: () => _change(_filter.copyWith(languages: const {})),
              ),
              for (final one in _named(profile.languages, _filter.languages))
                WordChip(
                  label: one.name,
                  isChosen: true,
                  onTap: () => _change(
                    _filter.copyWith(
                      languages: turned(_filter.languages, one.code),
                    ),
                  ),
                ),
              _more(strings.meetChoose, _Part.languages),
            ],
          ),
        if (!_filter.isEmpty)
          WeCanButton(
            label: strings.meetClearAll,
            kind: WeCanButtonKind.text,
            onPressed: () => _change(const PeopleFilter()),
          ),
      ],
    );
  }

  Widget _more(String label, _Part part) =>
      WordChip(label: label, isChosen: false, onTap: () => _open(part));

  static List<Choice> _named(List<Choice> all, Set<String> codes) => [
    for (final one in all)
      if (codes.contains(one.code)) one,
  ];

  Widget _partPage(_Part part) {
    final strings = _strings;
    final profile = ref.watch(profileControllerProvider).value;
    void edit(PeopleFilter draft) => setState(() => _draft = draft);
    final (title, hint, children) = switch (part) {
      _Part.interests => (
        strings.meetInterestsTitle,
        _count(_draft.interests.length, PeopleFilter.mostInterests),
        WordChoices(
          choices: profile?.interests ?? const [],
          chosen: _draft.interests,
          most: PeopleFilter.mostInterests,
          onChanged: (codes) => edit(_draft.copyWith(interests: codes)),
        ),
      ),
      _Part.languages => (
        strings.meetLanguagesTitle,
        _count(_draft.languages.length, PeopleFilter.mostLanguages),
        WordChoices(
          choices: profile?.languages ?? const [],
          chosen: _draft.languages,
          most: PeopleFilter.mostLanguages,
          onChanged: (codes) => edit(_draft.copyWith(languages: codes)),
        ),
      ),
      _Part.city => (
        strings.meetCityTitle,
        null,
        CitySearch(
          chosen: _draft.area,
          onChanged: (area) => edit(_draft.copyWith(area: () => area)),
        ),
      ),
      _Part.age => (
        strings.meetAge,
        null,
        AgeChoice(
          ages: _draft.ages ?? allAges,
          onChanged: (ages) => edit(_draft.copyWith(ages: () => ages)),
        ),
      ),
    };
    return AskPage(
      key: ValueKey(part),
      isStep: true,
      onBack: _leavePart,
      title: title,
      hint: hint,
      buttonLabel: part == _Part.age ? strings.meetUseAge : strings.meetDone,
      onDone: () => _leavePart(
        // Every age is the same as any age, which also finds people who do
        // not show theirs.
        kept: _draft.ages == allAges
            ? _draft.copyWith(ages: () => null)
            : _draft,
      ),
      second: part == _Part.age
          ? (
              label: strings.meetAnyAge,
              onTap: () => _leavePart(kept: _filter.copyWith(ages: () => null)),
            )
          : null,
      children: [children],
    );
  }

  AskHint _count(int count, int most) => count >= most
      ? AskHint(_strings.profileChosenAll(most), tone: HintTone.strong)
      : AskHint(_strings.profileChosen(count, most));
}

class _Group extends StatelessWidget {
  const _Group({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => PageInset(
    child: Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.large),
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.extraSmall,
          children: [
            Semantics(
              header: true,
              child: Text(
                title,
                style: AppTypography.title3.style(
                  Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
            Wrap(spacing: AppSpacing.small, children: children),
          ],
        ),
      ),
    ),
  );
}
