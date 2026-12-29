import 'package:we_can/features/discovery/data/demo_chat.dart';
import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/data/demo_notice_repository.dart';
import 'package:we_can/features/discovery/data/demo_participation.dart';
import 'package:we_can/features/discovery/domain/app_notification.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/notification_repository.dart';

/// A few invented notifications about the demo's people and plans. The
/// number on the bell of the home page counts the unread ones.
final class DemoNotificationRepository implements NotificationRepository {
  DemoNotificationRepository(this._discovery)
    : _all = _discovery.isNewcomer
          ? const []
          : _samples(_discovery, _discovery.clock());

  final DemoDiscoveryRepository _discovery;
  final List<AppNotification> _all;

  Set<String> get _unread => _discovery.participation.unread;

  @override
  Future<ListPage<AppNotification>> notifications({String? cursor}) async {
    await Future<void>.delayed(_discovery.delay);
    final checked = _photoChecked();
    return ListPage([
      ?checked,
      for (final one in _all)
        if (!_discovery.participation.blocked.contains(one.actor?.userId) &&
            // This one is taken back once the chat was read.
            (one.kind != NotificationKind.messageReceived ||
                _unread.contains(one.id)))
          _unread.contains(one.id) ? one : one.asRead(),
    ]);
  }

  @override
  Future<void> markRead(String id) async => _unread.remove(id);

  @override
  Future<void> markAllRead({required AppNotification newest}) async =>
      _unread.removeAll([
        for (final one in _all)
          if (!one.createdAt.isAfter(newest.createdAt)) one.id,
      ]);

  /// Tells about a photo that was sent and approved since the app opened.
  AppNotification? _photoChecked() {
    if (!_discovery.profile.wasChecked) return null;
    final one = _one(
      _discovery,
      NotificationKind.photoApproved,
      _checkedAt ??= _discovery.clock(),
      id: DemoParticipation.photoChecked,
    );
    return _unread.contains(one.id) ? one : one.asRead();
  }

  DateTime? _checkedAt;

  static List<AppNotification> _samples(
    DemoDiscoveryRepository discovery,
    DateTime now,
  ) => [
    _one(
      discovery,
      NotificationKind.activityInvited,
      now.subtract(const Duration(minutes: 10)),
      from: 'asha',
      about: const ItemRef(ItemType.activity, 'spice'),
    ),
    _one(
      discovery,
      NotificationKind.connectionRequested,
      now.subtract(const Duration(minutes: 40)),
      from: 'kiran',
    ),
    _one(
      discovery,
      NotificationKind.communityReplied,
      now.subtract(const Duration(hours: 2)),
      from: 'bikash',
      about: const ItemRef(ItemType.community, 'cyclists'),
      subjectId: 'hello',
    ),
    _one(
      discovery,
      NotificationKind.messageReceived,
      now.subtract(const Duration(hours: 3)),
      from: DemoChat.earlierFriend,
      subjectId: DemoChat.earlierFriend,
    ),
    _one(
      discovery,
      NotificationKind.eventChanged,
      now.subtract(const Duration(days: 1)),
      about: const ItemRef(ItemType.event, 'hike'),
    ),
    _one(
      discovery,
      NotificationKind.activityRequested,
      now.subtract(const Duration(days: 1, hours: 2)),
      about: const ItemRef(
        ItemType.activity,
        DemoDiscoveryRepository.ownActivityId,
      ),
    ),
    _one(
      discovery,
      NotificationKind.communityAccepted,
      now.subtract(const Duration(days: 3)),
      about: const ItemRef(ItemType.community, 'cyclists'),
    ),
    _one(
      discovery,
      NotificationKind.photoApproved,
      now.subtract(const Duration(days: 4)),
    ),
    _one(
      discovery,
      NotificationKind.reportReviewed,
      now.subtract(const Duration(days: 6)),
    ),
    for (final (kind, notice) in const [
      (NotificationKind.contentRemoved, DemoNoticeRepository.removal),
      (NotificationKind.warningReceived, DemoNoticeRepository.warning),
    ])
      _one(
        discovery,
        kind,
        now.subtract(DemoNoticeRepository.age[notice]!),
        subjectId: notice,
      ),
  ];

  static AppNotification _one(
    DemoDiscoveryRepository discovery,
    NotificationKind kind,
    DateTime createdAt, {
    String? from,
    ItemRef? about,
    String? subjectId,
    String? id,
  }) {
    final person = from == null
        ? null
        : discovery.find(ItemRef(ItemType.person, from));
    final title = switch (about == null ? null : discovery.find(about)) {
      Activity(:final title) || Event(:final title) => title,
      Community(:final name) => name,
      _ => null,
    };
    return AppNotification(
      id: id ?? kind.name,
      kind: kind,
      createdAt: createdAt,
      createdAtText: createdAt.toUtc().toIso8601String(),
      isRead: false,
      subjectId: subjectId,
      actor: person is Person
          ? (userId: person.id, name: person.displayName, photo: person.photo)
          : null,
      subject: about != null && title != null
          ? (ref: about, title: title)
          : null,
    );
  }
}
