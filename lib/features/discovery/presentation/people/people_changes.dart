import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/features/discovery/domain/contact.dart';
import 'package:we_can/features/discovery/presentation/home/home_controller.dart';
import 'package:we_can/features/discovery/presentation/people/cards/cards_controller.dart';
import 'package:we_can/features/discovery/presentation/people/people_controllers.dart';

/// Shows a change between the person and [userId] on every page that is
/// open. Lists that hold people keep their place and are not loaded again.
void contactChanged(
  WidgetRef ref,
  String userId,
  ContactState contact, [
  String? contactId,
]) {
  if (ref.read(peopleProvider.exists)) {
    ref
        .read(peopleProvider.notifier)
        .change(
          (people) => [
            for (final person in people)
              person.id == userId
                  ? person.withContact(contact, contactId)
                  : person,
          ],
        );
  }
  final page = personProvider(userId);
  if (ref.read(page.exists)) ref.read(page.notifier).put(contact, contactId);
  if (contact != ContactState.none && ref.read(cardsProvider.exists)) {
    ref.read(cardsProvider.notifier).drop(userId);
  }
  ref
    ..invalidate(connectionRequestsProvider)
    ..invalidate(connectionListProvider);
}

/// Takes somebody who was blocked off every page.
void personLeft(WidgetRef ref, String userId) {
  if (ref.read(peopleProvider.exists)) {
    ref
        .read(peopleProvider.notifier)
        .change(
          (people) => [
            for (final person in people)
              if (person.id != userId) person,
          ],
        );
  }
  if (ref.read(cardsProvider.exists)) {
    ref.read(cardsProvider.notifier).drop(userId);
  }
  ref
    ..invalidate(connectionRequestsProvider)
    ..invalidate(connectionListProvider)
    ..invalidate(homeControllerProvider);
}
