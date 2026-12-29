import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/now_report_target.dart';
import 'package:we_can/features/discovery/domain/report_reason.dart';

/// Reports content to WeCan's team, and keeps two people apart.
///
/// Failures are thrown as `AppException`. The other person is never told.
abstract interface class SafetyRepository {
  Future<void> report(ItemRef ref, ReportReason reason);

  /// Reports what somebody wrote in a WE CAN NOW session or invitation. The
  /// reasons are those for a person.
  Future<void> reportNow(NowReportTarget target, ReportReason reason);

  /// Reports one message of somebody else. The report keeps a copy of that
  /// message alone. The reasons are those for a person.
  Future<void> reportMessage(String messageId, ReportReason reason);

  /// Reports one photo of somebody's profile. The reasons are those for a
  /// person.
  Future<void> reportPhoto(String photoId, ReportReason reason);

  /// Reports what somebody wrote with their connection request. The reasons
  /// are those for a person.
  Future<void> reportRequest(String requestId, ReportReason reason);

  /// Reports what somebody wrote in a community, or an answer to it. The
  /// reasons are those for a person.
  Future<void> reportPost(String postId, ReportReason reason);

  Future<void> reportReply(String replyId, ReportReason reason);

  /// Works at once and in both directions. It also ends a connection and
  /// cancels requests between the two.
  Future<void> block(String userId);
}
