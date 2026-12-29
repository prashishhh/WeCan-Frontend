import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';

/// Reads one thing and lets the person take part in it. People are not
/// things: `PeopleRepository` supplies them.
///
/// Failures are thrown as `AppException` with the backend's code. Every
/// action can be repeated safely: the backend answers a second one like the
/// first.
abstract interface class ItemRepository {
  Future<ItemPageData> page(ItemRef ref);

  Future<void> setSaved(ItemRef ref, {required bool saved});

  /// Joins an activity or community, or asks to, and registers for an event.
  Future<void> join(ItemRef ref);

  /// Leaves it, or takes the request back.
  Future<void> leave(ItemRef ref);

  /// Sends [introduction], from 1 to [longestIntroduction] characters. Only
  /// the person who published the opportunity reads it.
  Future<void> apply(String opportunityId, {required String introduction});

  Future<void> withdrawApplication(
    String opportunityId, {
    required String applicationId,
  });

  static const longestIntroduction = 200;
}
