import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/core/errors/app_exception.dart';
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

/// Supplies one of them, for an address that names nobody the app knows.
final freePersonProvider = FutureProvider.autoDispose
    .family<FreePerson, String>(
      (ref, id) => ref.watch(nowRepositoryProvider).freePerson(id),
      retry: (_, _) => null,
    );

class FreePeopleController extends PagedController<FreePerson> {
  @override
  Future<ListPage<FreePerson>> load(String? cursor) =>
      ref.read(nowRepositoryProvider).freePeople(cursor: cursor);

  @override
  PhotoLinks? photoOf(FreePerson item) => item.person.photo;

  @override
  String idOf(FreePerson item) => item.sessionId;

  /// Reads the start of the list again without moving what the person is
  /// looking at. The server does not say when somebody becomes free, so an
  /// open page asks once a minute. A failure changes nothing.
  Future<void> refreshQuietly() async {
    if (state.value == null || state.isLoading) return;
    final ListPage<FreePerson> page;
    try {
      page = await load(null);
    } on AppException {
      return;
    }
    if (!ref.mounted) return;
    final current = state.value;
    if (current == null || state.isLoading || current.isLoadingMore) return;
    final hasOnlyThisPage =
        page.nextCursor == null || current.items.length <= ListPage.size;
    final fresh = {for (final one in page.items) idOf(one)};
    state = AsyncData(
      PagedItems(
        items: [
          ...page.items,
          if (!hasOnlyThisPage)
            for (final one in current.items.skip(ListPage.size))
              if (!fresh.contains(idOf(one))) one,
        ],
        nextCursor: hasOnlyThisPage ? page.nextCursor : current.nextCursor,
        moreFailed: current.moreFailed,
      ),
    );
  }

  /// Asks to meet, and marks the row so nobody is asked twice.
  Future<void> invite(String sessionId, {required String note}) async {
    await ref.read(nowRepositoryProvider).invite(sessionId, note: note);
    if (ref.mounted) markInvited(sessionId);
  }

  void markInvited(String sessionId) => change(
    (people) => [
      for (final one in people)
        one.sessionId == sessionId ? one.asInvited() : one,
    ],
  );
}
