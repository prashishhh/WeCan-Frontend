import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/time/clock.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/people_repository.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/people/people_controllers.dart';
import 'package:we_can/features/discovery/presentation/photo_expiry.dart';

/// The cards that are still to be answered, the next one first.
final class CardDeck {
  const CardDeck({
    required this.cards,
    this.saved,
    this.isLoadingMore = false,
    this.problem,
  });

  final List<Person> cards;

  /// Whom the last kept choice was about. It can be undone.
  final Person? saved;
  final bool isLoadingMore;

  /// Why no more cards came. Only matters once there are none left.
  final AppException? problem;

  CardDeck copyWith({
    List<Person>? cards,
    Person? Function()? saved,
    bool? isLoadingMore,
    AppException? Function()? problem,
  }) => CardDeck(
    cards: cards ?? this.cards,
    saved: saved == null ? this.saved : saved(),
    isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    problem: problem == null ? this.problem : problem(),
  );
}

/// Supplies the cards and keeps what the person says about them.
final cardsProvider =
    AsyncNotifierProvider.autoDispose<CardsController, CardDeck>(
      CardsController.new,
      retry: (_, _) => null,
    );

class CardsController extends AsyncNotifier<CardDeck> {
  /// The next cards are asked for when this many are left.
  static const _fewLeft = 3;

  /// Everybody who had a card. The backend may send somebody again before
  /// the choice about them has arrived.
  final _seen = <String>{};

  /// Whether the backend had nobody new the last time.
  var _isComplete = false;

  @override
  Future<CardDeck> build() async {
    final filter = ref.watch(peopleFilterProvider);
    _seen.clear();
    _isComplete = false;
    final cards = await ref.watch(peopleRepositoryProvider).cards(filter);
    _seen.addAll(cards.map((card) => card.id));
    _isComplete = cards.isEmpty;
    reloadWhenPhotosExpire(
      ref,
      cards.firstOrNull?.photo?.expiresAt,
      ref.read(clockProvider)(),
    );
    return CardDeck(cards: cards);
  }

  void _edit(CardDeck Function(CardDeck deck) edit) {
    final deck = state.value;
    if (ref.mounted && deck != null) state = AsyncData(edit(deck));
  }

  /// Takes the card of [userId] away without a choice.
  void drop(String userId) {
    _edit(
      (deck) => deck.copyWith(
        cards: [
          for (final card in deck.cards)
            if (card.id != userId) card,
        ],
        saved: deck.saved?.id == userId ? () => null : null,
      ),
    );
    unawaited(_loadAhead());
  }

  /// Keeps the choice about [person], whose card leaves at once. Returns
  /// what the two have now when both want to connect.
  ///
  /// Somebody who is gone meanwhile is skipped without a word. After any
  /// other failure the card comes back, unless the two are in contact
  /// already.
  Future<NewConnection?> choose(Person person, PersonChoice choice) async {
    _edit(
      (deck) => deck.copyWith(
        cards: [
          for (final card in deck.cards)
            if (card.id != person.id) card,
        ],
        saved: () => null,
      ),
    );
    try {
      final connection = await ref
          .read(peopleRepositoryProvider)
          .choose(person.id, choice);
      if (connection == null) {
        _edit((deck) => deck.copyWith(saved: () => person));
      }
      return connection;
    } on AppException catch (error) {
      if (error.failure == AppFailure.notFound) return null;
      if (error.code != 'already_connected' &&
          error.code != 'request_already_waiting') {
        _putFirst(person);
      }
      rethrow;
    } finally {
      unawaited(_loadAhead());
    }
  }

  /// Takes the last choice back and shows that card again.
  Future<void> undo() async {
    final person = state.value?.saved;
    if (person == null) return;
    await ref.read(peopleRepositoryProvider).undoChoice(person.id);
    _edit((deck) => deck.copyWith(saved: () => null));
    _putFirst(person);
  }

  void _putFirst(Person person) => _edit(
    (deck) => deck.copyWith(
      cards: [
        person,
        for (final card in deck.cards)
          if (card.id != person.id) card,
      ],
    ),
  );

  Future<void> _loadAhead() async {
    if (!ref.mounted) return;
    final deck = state.value;
    if (deck == null ||
        deck.isLoadingMore ||
        _isComplete ||
        deck.cards.length > _fewLeft) {
      return;
    }
    _edit((deck) => deck.copyWith(isLoadingMore: true, problem: () => null));
    try {
      final filter = ref.read(peopleFilterProvider);
      final more = await ref.read(peopleRepositoryProvider).cards(filter);
      // Another filter has cards of its own.
      if (!ref.mounted || filter != ref.read(peopleFilterProvider)) return;
      final fresh = [
        for (final card in more)
          if (_seen.add(card.id)) card,
      ];
      _isComplete = fresh.isEmpty;
      _edit(
        (deck) => deck.copyWith(
          cards: [...deck.cards, ...fresh],
          isLoadingMore: false,
        ),
      );
    } on AppException catch (error) {
      _edit(
        (deck) => deck.copyWith(isLoadingMore: false, problem: () => error),
      );
    }
  }
}
