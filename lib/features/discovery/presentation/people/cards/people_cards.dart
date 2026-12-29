import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/layout/feature_words.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/features/discovery/domain/contact.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/people_repository.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/people/cards/cards_controller.dart';
import 'package:we_can/features/discovery/presentation/people/cards/person_big_card.dart';
import 'package:we_can/features/discovery/presentation/people/cards/swipe_layers.dart';
import 'package:we_can/features/discovery/presentation/people/people_actions.dart';
import 'package:we_can/features/discovery/presentation/people/people_changes.dart';
import 'package:we_can/features/discovery/presentation/people/people_controllers.dart';
import 'package:we_can/features/discovery/presentation/people/people_text.dart';
import 'package:we_can/features/discovery/presentation/people/widgets/people_problem.dart';
import 'package:we_can/features/discovery/presentation/profile/widgets/notice_sheet.dart';
import 'package:we_can/features/discovery/presentation/safety/person_safety.dart';

/// People one at a time. Swiping right or "Connect" says that the person
/// would like to meet somebody, swiping left or "Not now" that they would
/// not.
///
/// The page says only that a choice was saved, never what the other person
/// chose. The two buttons do the same as swiping, for everybody who cannot
/// or does not want to swipe.
class PeopleCards extends ConsumerStatefulWidget {
  const PeopleCards({
    required this.parts,
    required this.header,
    required this.onOpen,
    required this.onGoToList,
    required this.onSessionEnded,
    super.key,
  });

  /// The way back to the list, for the navy page.
  final Widget parts;

  /// The same on the plain page, which says why there are no cards.
  final Widget header;
  final ValueChanged<HomeDestination> onOpen;
  final VoidCallback onGoToList;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<PeopleCards> createState() => _PeopleCardsState();
}

class _PeopleCardsState extends ConsumerState<PeopleCards>
    with ActionRunner, PersonSafety, PeopleActions {
  final _swipe = SwipeController();

  /// A card has to fit the screen as a whole. Whoever needs larger letters
  /// has the list, where everything grows.
  static const _maxScale = 1.3;

  CardsController get _cards => ref.read(cardsProvider.notifier);

  @override
  void open(HomeDestination destination) => widget.onOpen(destination);

  @override
  void endSession() => widget.onSessionEnded();

  /// The card itself is gone already when a refusal says that the two are
  /// in contact.
  @override
  Future<void> reload() async => ref.invalidate(peopleProvider);

  Future<void> _choose(Person person, PersonChoice choice) async {
    unawaited(AppHaptics.tap());
    final NewConnection? connection;
    try {
      connection = await _cards.choose(person, choice);
    } on AppException catch (error) {
      if (!mounted) return;
      if (error.failure == AppFailure.rateLimited) {
        await showNoticeSheet(
          context,
          title: strings.meetEnough,
          message: strings.meetEnoughCards,
        );
      } else {
        await explain(error);
      }
      return;
    }
    if (connection == null || !mounted) return;
    unawaited(AppHaptics.success());
    contactChanged(
      ref,
      person.id,
      ContactState.connected,
      connection.connectionId,
    );
    open(
      ConnectedDestination(
        name: person.displayName,
        photo: person.photo?.large,
        conversationId: connection.conversationId,
        shared: person.sharedInterests.isEmpty
            ? null
            : person.sharedInText(strings),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(cardsProvider, (_, next) {
      if (next.error case AppException(failure: AppFailure.unauthorized)) {
        widget.onSessionEnded();
      }
    });
    final state = ref.watch(cardsProvider);
    // Cards of another filter do not linger.
    final deck = state.isReloading ? null : state.value;
    final problem = state.hasError && !state.isLoading
        ? state.error
        : deck != null && deck.cards.isEmpty && !deck.isLoadingMore
        ? deck.problem
        : null;
    if (problem != null) return _problem(problem);
    final colors = AppPanelColors.of(context);
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: ColoredBox(
        color: colors.feature,
        child: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppSpacing.small),
              MediaQuery.withClampedTextScaling(
                maxScaleFactor: _maxScale,
                child: widget.parts,
              ),
              Expanded(
                child: deck == null || deck.cards.isEmpty && deck.isLoadingMore
                    ? Center(
                        child: CircularProgressIndicator(
                          color: colors.onFeature,
                          semanticsLabel: strings.homeLoading,
                        ),
                      )
                    : deck.cards.isEmpty
                    ? _nobody(deck)
                    : MediaQuery.withClampedTextScaling(
                        maxScaleFactor: _maxScale,
                        child: _deck(deck),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _deck(CardDeck deck) {
    final person = deck.cards.first;
    final next = deck.cards.elementAtOrNull(1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SwipeLayers(
            controller: _swipe,
            frontKey: person.id,
            front: _card(person),
            nextKey: next?.id,
            next: next == null ? null : _card(next),
            onLeft: (side) => _choose(
              person,
              side == SwipeSide.right
                  ? PersonChoice.connect
                  : PersonChoice.notNow,
            ),
          ),
        ),
        PageInset(
          child: Row(
            spacing: AppSpacing.small,
            children: [
              Expanded(
                child: WeCanButton(
                  label: strings.notNow,
                  kind: WeCanButtonKind.onFeatureQuiet,
                  onPressed: () => _swipe.leave(SwipeSide.left),
                ),
              ),
              Expanded(
                child: WeCanButton(
                  label: strings.offerConnect,
                  kind: WeCanButtonKind.onFeature,
                  onPressed: () => _swipe.leave(SwipeSide.right),
                ),
              ),
            ],
          ),
        ),
        PageInset(child: _below(deck, person)),
        const SizedBox(height: AppSpacing.extraSmall),
      ],
    );
  }

  Widget _card(Person person) => PersonBigCard(
    person: person,
    onOpen: () => open(ItemDestination(person)),
    onMore: () => openMenu(userId: person.id, name: person.displayName),
  );

  /// What became of the last card, and writing to this one.
  Widget _below(CardDeck deck, Person person) {
    final saved = deck.saved;
    return Row(
      mainAxisAlignment: saved == null
          ? MainAxisAlignment.center
          : MainAxisAlignment.spaceBetween,
      children: [
        if (saved != null) _undo(),
        Flexible(
          child: _TextStep(
            label: strings.meetSendNote,
            onTap: () => connect(person.id, person.displayName),
          ),
        ),
      ],
    );
  }

  Widget _undo() => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: AppSpacing.smallMedium,
    children: [
      Semantics(
        liveRegion: true,
        child: Text(
          strings.meetSaved,
          style: AppTypography.subheadline.style(
            AppPanelColors.of(context).onFeatureSecondary,
          ),
        ),
      ),
      _TextStep(
        label: strings.meetUndo,
        onTap: isBusy ? null : () => run(_cards.undo),
      ),
    ],
  );

  Widget _nobody(CardDeck deck) => Center(
    child: SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FeatureWords(
            first: strings.meetNobodyNew,
            second: strings.meetRightNow,
            message: strings.meetNobodyNewBody,
          ),
          PageInset(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                WeCanButton(
                  label: strings.meetChangeFilter,
                  kind: WeCanButtonKind.onFeature,
                  onPressed: () => open(const PeopleFilterDestination()),
                ),
                WeCanButton(
                  label: strings.meetGoToList,
                  kind: WeCanButtonKind.onFeatureText,
                  onPressed: widget.onGoToList,
                ),
                if (deck.saved != null) Center(child: _undo()),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _problem(Object problem) => SafeArea(
    bottom: false,
    child: SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          widget.header,
          PageInset(
            child: PeopleProblem(
              error: problem,
              offline: strings.meetOfflinePeople,
              onRetry: () => ref.invalidate(cardsProvider),
              onFinishProfile: finishProfile,
              onSeeRequests: () => open(const PeopleRequestsDestination()),
            ),
          ),
        ],
      ),
    ),
  );
}

/// A lesser step on navy that is only a word.
class _TextStep extends StatelessWidget {
  const _TextStep({required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    radius: AppRadius.pill,
    child: ConstrainedBox(
      constraints: const BoxConstraints(
        minWidth: AppSpacing.minTapTarget,
        minHeight: AppSpacing.minTapTarget,
      ),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Text(
          label,
          style: AppTypography.subheadline
              .withWeight(FontWeight.w600)
              .style(AppPanelColors.of(context).onFeature),
        ),
      ),
    ),
  );
}
