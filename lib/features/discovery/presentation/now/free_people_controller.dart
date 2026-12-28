import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/now_people.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_controller.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_items.dart';

/// Supplies the people who are free right now.
final freePeopleControllerProvider =
    AsyncNotifierProvider.autoDispose<
      FreePeopleController,
      PagedItems<FreePerson>
    >(FreePeopleController.new, retry: (_, _) => null);

class FreePeopleController extends PagedController<FreePerson> {
  @override
  Future<ListPage<FreePerson>> load(String? cursor) =>
      ref.read(nowRepositoryProvider).freePeople(cursor: cursor);

  @override
  PhotoLinks? photoOf(FreePerson item) => item.photo;

  @override
  String idOf(FreePerson item) => item.sessionId;

  /// Asks to meet, and marks the row so nobody is asked twice.
  Future<void> invite(FreePerson person) async {
    await ref.read(nowRepositoryProvider).invite(person.sessionId);
    if (ref.mounted) markInvited(person.sessionId);
  }

  void markInvited(String sessionId) => change(
    (people) => [
      for (final person in people)
        person.sessionId == sessionId ? person.asInvited() : person,
    ],
  );
}
