import 'package:intl/intl.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/features/discovery/domain/app_notification.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';

/// What a notification says, and where a tap on it leads.
extension NotificationWords on AppNotification {
  String sentence(AppLocalizations strings) {
    final code = kind.name;
    final name = actor?.name ?? strings.notificationSomeone;
    final title =
        subject?.title ?? strings.notificationSubject(kind.topic.name);
    final sentence = switch (kind.topic) {
      NotificationTopic.people => strings.notificationAboutPeople(code, name),
      NotificationTopic.activity => strings.notificationAboutActivity(
        code,
        name,
        title,
      ),
      NotificationTopic.event => strings.notificationAboutEvent(code, title),
      NotificationTopic.community => strings.notificationAboutCommunity(
        code,
        name,
        title,
      ),
      NotificationTopic.opportunity => strings.notificationAboutOpportunity(
        code,
        name,
        title,
      ),
      NotificationTopic.account => strings.notificationAboutAccount(code),
    };
    // "An activity was cancelled", without a title.
    return subject == null ? toBeginningOfSentenceCase(sentence) : sentence;
  }

  /// Null when there is nothing more to see.
  HomeDestination? get destination => switch (kind) {
    NotificationKind.connectionRequested ||
    NotificationKind.connectionAccepted ||
    NotificationKind.connectionMatched => switch (actor) {
      final actor? => RefDestination(ItemRef(ItemType.person, actor.userId)),
      null => null,
    },
    NotificationKind.messageReceived => switch (subjectId) {
      final chat? => ChatDestination(chat),
      null => null,
    },
    NotificationKind.nowInvitationReceived ||
    NotificationKind.nowInvitationAccepted => NowRequestsDestination(
      requestId: subjectId,
    ),
    // The plan is gone, so there is nothing to open but the page itself.
    NotificationKind.nowPlanCancelled ||
    NotificationKind.nowEnding => const NowDestination(),
    NotificationKind.photoApproved => const ProfileDestination(
      photoWasApproved: true,
    ),
    NotificationKind.photoRefused => const ProfileDestination(),
    NotificationKind.newNameRequired => const NamesDestination(),
    NotificationKind.warningReceived ||
    NotificationKind.contentRemoved => switch (subjectId) {
      final notice? => NoticeDestination(notice),
      null => null,
    },
    NotificationKind.activityRequested => _planPart(PlanPart.requests),
    NotificationKind.eventCoverApproved ||
    NotificationKind.eventCoverRefused => _planPart(PlanPart.cover),
    NotificationKind.eventUpdated => _planPart(PlanPart.updates),
    NotificationKind.communityRequested => _communityPart(
      CommunityPart.requests,
    ),
    NotificationKind.communityCoverApproved ||
    NotificationKind.communityCoverRefused => _communityPart(
      CommunityPart.cover,
    ),
    NotificationKind.communityReplied when subjectId != null => PostDestination(
      subjectId!,
    ),
    _ => switch (subject) {
      final subject? => RefDestination(subject.ref),
      null => null,
    },
  };

  HomeDestination? _communityPart(CommunityPart part) => switch (subject) {
    final subject? => CommunityPartDestination(subject.ref.id, part),
    null => null,
  };

  HomeDestination? _planPart(PlanPart part) => switch (subject) {
    final subject? => PlanPartDestination(subject.ref, part),
    null => null,
  };
}
