import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/photos/photo_picker.dart';
import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/plan_people.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/event_host/cover_page.dart';
import 'package:we_can/features/discovery/presentation/event_host/guests_page.dart';
import 'package:we_can/features/discovery/presentation/event_host/updates_page.dart';
import 'package:we_can/features/discovery/presentation/event_host/write_update_page.dart';

import 'fake_item_repository.dart';
import 'fake_plan_host.dart';
import 'page_harness.dart';
import 'plan_samples.dart';

final class _Photos implements PhotoPicker {
  String? path;
  AppException? failure;

  @override
  Future<String?> pick() async {
    if (failure case final failure?) throw failure;
    return path;
  }
}

/// A phone that cannot read the photo, and names the file in its answer.
class _BrokenPicker extends ImagePicker {
  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) => throw PlatformException(code: 'invalid', message: 'my-photo.jpg');
}

void main() {
  late FakePlanHost host;
  late FakeItemRepository items;
  late _Photos photos;
  late int closed;

  setUpAll(loadFonts);

  setUp(() {
    host = FakePlanHost();
    photos = _Photos();
    closed = 0;
  });

  EventDetails organized({
    PlanStatus status = PlanStatus.published,
    int registered = 42,
    NewCover? newCover,
    bool hasCover = false,
  }) => eventWith(
    role: PlanRole.organizer,
    status: status,
    registered: registered,
    newCover: newCover,
    cover: hasCover ? samplePhoto : null,
  );

  Widget guests() => GuestsPage(
    plan: mic,
    onBack: () => closed++,
    onFinishProfile: () {},
    onSessionEnded: () {},
  );

  Widget updates() => UpdatesPage(
    plan: mic,
    onBack: () => closed++,
    onFinishProfile: () {},
    onSessionEnded: () {},
  );

  Widget write({bool saysWhy = false}) => WriteUpdatePage(
    plan: mic,
    saysWhy: saysWhy,
    onClose: () => closed++,
    onFinishProfile: () {},
    onSessionEnded: () {},
  );

  Widget cover() => CoverPage(
    plan: mic,
    onBack: () => closed++,
    onFinishProfile: () {},
    onSessionEnded: () {},
  );

  Future<void> show(
    WidgetTester tester,
    Widget page,
    EventDetails details, {
    ({String name, bool isDark, double scale, Size size})? look,
  }) {
    items = FakeItemRepository(details);
    return showPage(
      tester,
      Scaffold(body: page),
      overrides: [
        discoveryRepositoryProvider.overrideWithValue(
          DemoDiscoveryRepository(clock: () => harnessNow),
        ),
        itemRepositoryProvider.overrideWithValue(items),
        planHostProvider.overrideWithValue(host),
        photoPickerProvider.overrideWithValue(photos),
      ],
      isDark: look?.isDark ?? false,
      scale: look?.scale ?? 1,
      size: look?.size ?? const Size(390, 844),
    );
  }

  Future<void> tap(WidgetTester tester, String label) async {
    await tester.tap(find.text(label).last);
    await tester.pumpAndSettle();
  }

  group('People who registered', () {
    setUp(
      () => host.registered = [
        EventGuest(
          userId: 'nima',
          name: 'Nima',
          registeredAt: harnessNow.subtract(const Duration(days: 1)),
        ),
      ],
    );

    testWidgets('lose their seat only after a question', (tester) async {
      await show(tester, guests(), organized());
      expect(find.text('42 registered'), findsOneWidget);
      expect(find.text('18 of 60 seats left'), findsOneWidget);
      await tap(tester, 'Remove');
      await tap(tester, 'Keep');
      expect(host.changes, isEmpty);
      await tap(tester, 'Remove');
      await tap(tester, 'Remove');
      expect(host.changes, ['remove guest nima']);
      expect(find.text('Nima'), findsNothing);
    });

    testWidgets('nobody yet', (tester) async {
      host.registered = const [];
      await show(tester, guests(), organized(registered: 0));
      expect(find.text('Nobody registered yet'), findsOneWidget);
    });
  });

  group('Updates', () {
    testWidgets('are listed, or explained when there are none', (tester) async {
      await show(tester, updates(), eventWith(role: PlanRole.registered));
      expect(find.text('No updates yet'), findsOneWidget);

      host.sent = [
        EventUpdate(id: 'one', text: 'Doors at 6:30.', sentAt: harnessNow),
      ];
      await tester.pumpWidget(const SizedBox());
      await show(tester, updates(), eventWith(role: PlanRole.registered));
      expect(find.text('Doors at 6:30.'), findsOneWidget);
    });

    testWidgets('trying again never sends one twice', (tester) async {
      await show(tester, write(), organized());
      await tap(tester, 'Send to 42 people');
      expect(host.changes, isEmpty);

      await tester.enterText(find.byType(TextField), ' Bring a coat. ');
      await tester.pumpAndSettle();
      host.changeFailure = const AppException(AppFailure.timeout);
      await tap(tester, 'Send to 42 people');
      expect(closed, 0);
      host.changeFailure = null;
      await tap(tester, 'Send to 42 people');
      expect(host.changes, ['send Bring a coat.', 'send Bring a coat.']);
      expect(host.updateIds.toSet(), hasLength(1));
      expect(closed, 1);
    });

    testWidgets('a refusal stands next to the words', (tester) async {
      await show(tester, write(), organized());
      await tester.enterText(find.byType(TextField), 'Hello');
      await tester.pumpAndSettle();
      host.changeFailure = const AppException(AppFailure.rateLimited);
      await tap(tester, 'Send to 42 people');
      expect(find.textContaining('5 updates today'), findsOneWidget);
      expect(find.text('Hello'), findsOneWidget);
    });

    testWidgets('leaving asks before words are lost', (tester) async {
      await show(tester, write(), organized());
      await tester.enterText(find.byType(TextField), 'Hello');
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tap(tester, 'Leave');
      expect(closed, 1);
      expect(host.changes, isEmpty);
    });

    testWidgets('the reason for cancelling can be left out', (tester) async {
      await show(
        tester,
        write(saysWhy: true),
        organized(status: PlanStatus.cancelled),
      );
      expect(find.text('Your event is cancelled'), findsOneWidget);
      await tap(tester, 'Not now');
      expect(closed, 1);
    });
  });

  group('The cover', () {
    testWidgets('is chosen, and choosing none changes nothing', (tester) async {
      await show(tester, cover(), organized());
      expect(find.text('No photo yet'), findsOneWidget);
      await tap(tester, 'Choose a photo');
      expect(host.changes, isEmpty);

      photos.path = '/tmp/one.jpg';
      await tap(tester, 'Choose a photo');
      expect(host.changes, ['cover /tmp/one.jpg']);
      expect(find.text('Sent to our team.'), findsOneWidget);
    });

    for (final (code, words) in [
      ('photo_not_readable', 'could not be read'),
      ('photo_too_small', 'too small'),
      ('photo_too_large', 'too large'),
      ('photos_unavailable', 'cannot be sent right now'),
    ]) {
      testWidgets('says why for $code', (tester) async {
        photos.path = '/tmp/one.jpg';
        host.changeFailure = AppException(AppFailure.validation, code: code);
        await show(tester, cover(), organized());
        await tap(tester, 'Choose a photo');
        expect(find.textContaining(words), findsOneWidget);
      });
    }

    testWidgets('waits for the team, or was refused', (tester) async {
      await show(
        tester,
        cover(),
        organized(
          hasCover: true,
          newCover: (links: samplePhoto, isRefused: false, refusal: null),
        ),
      );
      expect(find.text('Being checked'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await show(
        tester,
        cover(),
        organized(
          newCover: (
            links: samplePhoto,
            isRefused: true,
            refusal: 'It is too dark.',
          ),
        ),
      );
      expect(find.text('It is too dark.'), findsOneWidget);
      expect(find.text('Remove photo'), findsNothing);
    });

    testWidgets('is removed after a question', (tester) async {
      await show(tester, cover(), organized(hasCover: true));
      await tap(tester, 'Remove photo');
      await tap(tester, 'Keep');
      expect(host.changes, isEmpty);
      await tap(tester, 'Remove photo');
      await tap(tester, 'Remove photo');
      expect(host.changes, ['remove cover']);
    });

    test('an unreadable photo is reported without its name', () async {
      await expectLater(
        SystemPhotoPicker(_BrokenPicker()).pick(),
        throwsA(
          isA<AppException>()
              .having((error) => error.code, 'code', 'photo_not_readable')
              .having((error) => '$error', 'text', isNot(contains('my-photo'))),
        ),
      );
    });
  });

  for (final look in looks) {
    testWidgets('every page fits ${look.name}', (tester) async {
      host.sent = [
        EventUpdate(id: 'one', text: 'Doors at 6:30.', sentAt: harnessNow),
      ];
      for (final page in [
        guests(),
        updates(),
        write(),
        write(saysWhy: true),
        cover(),
      ]) {
        await tester.pumpWidget(const SizedBox());
        await show(tester, page, organized(hasCover: true), look: look);
        expect(tester.takeException(), isNull);
      }
    });
  }
}
