import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/report_reason.dart';

/// Reports content to WeCan's team, and keeps two people apart.
///
/// Failures are thrown as `AppException`. The other person is never told.
abstract interface class SafetyRepository {
  Future<void> report(ItemRef ref, ReportReason reason);

  /// Works at once and in both directions. It also ends a connection and
  /// cancels requests between the two.
  Future<void> block(String userId);
}
