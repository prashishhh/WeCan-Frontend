import 'package:we_can/features/discovery/domain/blocked_person.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';

/// The people the person blocked. Blocking somebody is part of
/// `SafetyRepository`.
///
/// Failures are thrown as `AppException`.
abstract interface class BlockListRepository {
  /// The last one blocked comes first.
  Future<ListPage<BlockedPerson>> blockedPeople({String? cursor});

  /// Lets the two find each other again. What was between them does not come
  /// back. It works as well when the block is gone already.
  Future<void> unblock(String userId);
}
