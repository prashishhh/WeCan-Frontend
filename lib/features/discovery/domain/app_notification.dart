import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';

/// The part of the app a notification belongs to.
enum NotificationTopic {
  people,
  activity,
  event,
  community,
  opportunity,

  /// Decisions of the team about the person's account, photo or reports.
  account,
}

/// What a notification says. The names are the backend's codes in camel
/// case. The app leaves out codes it does not know, because the backend can
/// add some at any time.
enum NotificationKind {
  connectionRequested(NotificationTopic.people),
  connectionAccepted(NotificationTopic.people),
  connectionMatched(NotificationTopic.people),
  messageReceived(NotificationTopic.people),
  nowInvitationReceived(NotificationTopic.people),
  nowInvitationAccepted(NotificationTopic.people),
  nowEnding(NotificationTopic.people),
  nowPlanCancelled(NotificationTopic.people),
  activityRequested(NotificationTopic.activity),
  activityAccepted(NotificationTopic.activity),
  activityDeclined(NotificationTopic.activity),
  activityInvited(NotificationTopic.activity),
  activityChanged(NotificationTopic.activity),
  activityCancelled(NotificationTopic.activity),
  activityReminder(NotificationTopic.activity),
  activityPlaceHidden(NotificationTopic.activity),
  eventApproved(NotificationTopic.event),
  eventRefused(NotificationTopic.event),
  eventCheckExpired(NotificationTopic.event),
  eventCoverApproved(NotificationTopic.event),
  eventCoverRefused(NotificationTopic.event),
  eventChangeApproved(NotificationTopic.event),
  eventChangeRefused(NotificationTopic.event),
  eventChangeExpired(NotificationTopic.event),
  eventRegistered(NotificationTopic.event),
  eventRegistrationRemoved(NotificationTopic.event),
  eventChanged(NotificationTopic.event),
  eventUpdated(NotificationTopic.event),
  eventCancelled(NotificationTopic.event),
  eventReminder(NotificationTopic.event),
  eventPlaceHidden(NotificationTopic.event),
  communityApproved(NotificationTopic.community),
  communityRefused(NotificationTopic.community),
  communityCoverApproved(NotificationTopic.community),
  communityCoverRefused(NotificationTopic.community),
  communityChangeApproved(NotificationTopic.community),
  communityChangeRefused(NotificationTopic.community),
  communityChanged(NotificationTopic.community),
  communityRequested(NotificationTopic.community),
  communityAccepted(NotificationTopic.community),
  communityInvited(NotificationTopic.community),
  communityRoleChanged(NotificationTopic.community),
  communityReplied(NotificationTopic.community),
  opportunityApproved(NotificationTopic.opportunity),
  opportunityRefused(NotificationTopic.opportunity),
  opportunityCheckExpired(NotificationTopic.opportunity),
  opportunityChangeApproved(NotificationTopic.opportunity),
  opportunityChangeRefused(NotificationTopic.opportunity),
  opportunityChanged(NotificationTopic.opportunity),
  opportunityClosing(NotificationTopic.opportunity),
  applicationReceived(NotificationTopic.opportunity),
  applicationAccepted(NotificationTopic.opportunity),
  applicationDeclined(NotificationTopic.opportunity),
  photoApproved(NotificationTopic.account),
  photoRefused(NotificationTopic.account),
  reportReviewed(NotificationTopic.account),
  warningReceived(NotificationTopic.account),
  contentRemoved(NotificationTopic.account),
  newNameRequired(NotificationTopic.account);

  const NotificationKind(this.topic);

  final NotificationTopic topic;

  static final _byCode = {
    for (final kind in values)
      kind.name.replaceAllMapped(
        RegExp('[A-Z]'),
        (letter) => '_${letter[0]!.toLowerCase()}',
      ): kind,
  };

  /// The kind the backend calls [code], or null for one it added later.
  static NotificationKind? parse(String code) => _byCode[code];
}

/// The person who caused a notification. The photo is null while they do
/// not appear in People.
typedef NotificationActor = ({String userId, String name, PhotoLinks? photo});

/// The plan, community or opportunity a notification is about, with its
/// title as it is now.
typedef NotificationSubject = ({ItemRef ref, String title});

/// Something that happened while the person was away.
///
/// It names what it is about and never holds the text of a message.
final class AppNotification {
  const AppNotification({
    required this.id,
    required this.kind,
    required this.createdAt,
    required this.createdAtText,
    required this.isRead,
    this.subjectId,
    this.actor,
    this.subject,
  });

  final String id;
  final NotificationKind kind;
  final DateTime createdAt;

  /// The same moment exactly as the backend wrote it. It is sent back
  /// unchanged to mark everything up to here as read.
  final String createdAtText;
  final bool isRead;

  /// Names what it is about where [subject] cannot, such as a request to
  /// meet.
  final String? subjectId;

  /// Null when nobody is named: a reminder, a decision of the team, or a
  /// request to join, which stands for everybody who waits.
  final NotificationActor? actor;

  /// Null when it is about nothing with a page of its own, or about
  /// something the person may not open now. The app then names no title,
  /// not even one it showed before, and opens nothing.
  final NotificationSubject? subject;

  AppNotification asRead() => AppNotification(
    id: id,
    kind: kind,
    createdAt: createdAt,
    createdAtText: createdAtText,
    isRead: true,
    subjectId: subjectId,
    actor: actor,
    subject: subject,
  );
}
