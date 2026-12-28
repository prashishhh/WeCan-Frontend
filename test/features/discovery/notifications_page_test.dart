import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations_en.dart';
import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/data/demo_notification_repository.dart';
import 'package:we_can/features/discovery/domain/app_notification.dart';
import 'package:we_can/features/discovery/domain/discovery_home.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/notification_repository.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/notifications/notification_words.dart';
import 'package:we_can/features/discovery/presentation/notifications/notifications_page.dart';

import 'fake_discovery_repository.dart';
import 'page_harness.dart';

final class _FakeNotifications implements NotificationRepository {
  List<AppNotification> items = [];
  AppException? failure;
  AppException? changeFailure;
  final read = <String>[];
  final readUntil = <DateTime>[];

  @override
  Future<ListPage<AppNotification>> notifications({String? cursor}) async {
    if (failure case final failure?) throw failure;
    return ListPage(items);
  }

  @override
  Future<void> markRead(String id) async {
    read.add(id);
    if (changeFailure case final failure?) throw failure;
  }

  @override
  Future<void> markAllRead({required DateTime until}) async {
    readUntil.add(until);
    if (changeFailure case final failure?) throw failure;
  }
}

void main() {
  late _FakeNotifications notifications;
  late List<HomeDestination> opened;
  late int sessionsEnded;

  const walk = ItemRef(ItemType.activity, 'walk');

  AppNotification one(
    NotificationKind kind, {
    Duration ago = const Duration(minutes: 10),
    bool isRead = false,
    String? from,
    NotificationSubject? about,
  }) => AppNotification(
    id: kind.name,
    kind: kind,
    createdAt: harnessNow.subtract(ago),
    isRead: isRead,
    actor: from == null ? null : (userId: 'u1', name: from, photo: null),
    subject: about,
  );

  setUpAll(loadFonts);

  setUp(() {
    notifications = _FakeNotifications();
    opened = [];
    sessionsEnded = 0;
  });

  Future<void> show(
    WidgetTester tester, {
    NotificationRepository? from,
    ({String name, bool isDark, double scale, Size size})? look,
  }) => showPage(
    tester,
    NotificationsPage(
      onOpen: opened.add,
      onBack: () {},
      onSessionEnded: () => sessionsEnded++,
    ),
    overrides: [
      notificationRepositoryProvider.overrideWithValue(from ?? notifications),
      discoveryRepositoryProvider.overrideWithValue(
        FakeDiscoveryRepository(const DiscoveryHome(area: null)),
      ),
    ],
    isDark: look?.isDark ?? false,
    scale: look?.scale ?? 1,
    size: look?.size ?? const Size(390, 844),
  );

  group('the words', () {
    final strings = AppLocalizationsEn();

    test('exist for every kind the backend has', () {
      for (final kind in NotificationKind.values) {
        final code = kind.name.replaceAllMapped(
          RegExp('[A-Z]'),
          (letter) => '_${letter[0]!.toLowerCase()}',
        );
        expect(NotificationKind.parse(code), kind);
        expect(one(kind).sentence(strings), isNotEmpty, reason: kind.name);
      }
      expect(NotificationKind.parse('added_later'), isNull);
    });

    test('work without a title or a name', () {
      expect(
        one(
          NotificationKind.activityCancelled,
          about: (ref: walk, title: null),
        ).sentence(strings),
        'An activity was cancelled.',
      );
      // The backend names nobody here: it stands for everybody who waits.
      expect(
        one(
          NotificationKind.activityRequested,
          about: (ref: walk, title: 'Market walk'),
        ).sentence(strings),
        'Someone is waiting to join Market walk.',
      );
    });

    test('keep a title that starts with a small letter', () {
      expect(
        one(
          NotificationKind.eventCancelled,
          about: (ref: const ItemRef(ItemType.event, 'e'), title: 'photo walk'),
        ).sentence(strings),
        'photo walk was cancelled.',
      );
    });
  });

  testWidgets('are grouped by day, the newest first', (tester) async {
    notifications.items = [
      one(NotificationKind.photoApproved),
      one(NotificationKind.reportReviewed, ago: const Duration(hours: 11)),
      one(NotificationKind.nowEnding, ago: const Duration(days: 4)),
    ];
    await show(tester);
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(top('Today'), lessThan(top('Yesterday')));
    expect(top('Yesterday'), lessThan(top('Earlier')));
    expect(find.text('10 minutes ago'), findsOneWidget);
  });

  testWidgets('one opens its page and is read, even without a title', (
    tester,
  ) async {
    notifications
      ..items = [
        one(
          NotificationKind.activityInvited,
          from: 'Asha',
          about: (ref: walk, title: null),
        ),
      ]
      // Taken back in the meantime: not worth a message.
      ..changeFailure = const AppException(AppFailure.notFound);
    await show(tester);
    final row = find.bySemanticsLabel(RegExp('Not read yet. Asha invited you'));
    expect(row, findsOneWidget);
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect((opened.single as RefDestination).ref, walk);
    expect(notifications.read, ['activityInvited']);
    expect(row, findsNothing);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('one without a page is only marked as read', (tester) async {
    notifications.items = [one(NotificationKind.reportReviewed)];
    await show(tester);
    await tester.tap(find.textContaining('We looked at your report'));
    await tester.pumpAndSettle();
    expect(opened, isEmpty);
    expect(notifications.read, ['reportReviewed']);
  });

  testWidgets('can all be marked as read, up to the newest one shown', (
    tester,
  ) async {
    notifications.items = [
      one(NotificationKind.photoApproved),
      one(NotificationKind.reportReviewed, ago: const Duration(days: 1)),
    ];
    await show(tester);
    await tester.tap(find.text('Mark all as read'));
    await tester.pumpAndSettle();
    expect(notifications.readUntil, [
      harnessNow.subtract(const Duration(minutes: 10)),
    ]);
    expect(find.text('Mark all as read'), findsNothing);
  });

  testWidgets('stay unread when marking all fails', (tester) async {
    notifications
      ..items = [one(NotificationKind.photoApproved)]
      ..changeFailure = const AppException(AppFailure.networkUnavailable);
    await show(tester);
    await tester.tap(find.text('Mark all as read'));
    await tester.pumpAndSettle();
    expect(find.text('Mark all as read'), findsOneWidget);
  });

  testWidgets('say plainly when there are none', (tester) async {
    await show(tester);
    expect(find.textContaining('Nothing new.'), findsOneWidget);
    expect(find.text('Mark all as read'), findsNothing);
  });

  testWidgets('tell when the session ended', (tester) async {
    notifications.failure = const AppException(AppFailure.unauthorized);
    await show(tester);
    expect(sessionsEnded, 1);
  });

  for (final look in looks) {
    testWidgets('fit ${look.name}', (tester) async {
      final semantics = tester.ensureSemantics();
      final demo = DemoDiscoveryRepository(
        clock: () => harnessNow,
        delay: Duration.zero,
      );
      await show(tester, from: DemoNotificationRepository(demo), look: look);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      semantics.dispose();
    });
  }
}
