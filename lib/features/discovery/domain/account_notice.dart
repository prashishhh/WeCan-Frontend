import 'package:we_can/features/discovery/domain/report_reason.dart';

/// What the team decided about the person.
enum NoticeKind { warning, contentRemoved }

/// What the team can remove, with the backend's codes in camel case.
enum RemovedContent {
  profile,
  connectionRequest,
  message,
  photo,
  nowSession,
  nowInvitation,
  activity,
  event,
  community,
  communityPost,
  communityReply,
  opportunity,
  opportunityApplication,
}

/// A decision of the team about the person's account or something they
/// wrote. It never says who reported it.
final class AccountNotice {
  const AccountNotice({
    required this.id,
    required this.kind,
    required this.createdAt,
    this.rule,
    this.removed,
  });

  final String id;
  final NoticeKind kind;
  final DateTime createdAt;

  /// The rule that was broken. Null for one the app does not know yet.
  final ReportReason? rule;

  /// Null for a warning, and for a kind the app does not know yet.
  final RemovedContent? removed;
}
