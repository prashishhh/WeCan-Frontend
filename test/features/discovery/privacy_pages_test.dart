import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/config/app_config.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/links/external_link_opener.dart';
import 'package:we_can/features/discovery/domain/block_list_repository.dart';
import 'package:we_can/features/discovery/domain/blocked_person.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/privacy/blocked_page.dart';
import 'package:we_can/features/discovery/presentation/privacy/privacy_page.dart';
import 'package:we_can/features/discovery/presentation/profile/profile_part.dart';
import 'package:we_can/features/users/domain/account_names.dart';

import 'fake_profile_repository.dart';
import 'page_harness.dart';

final class _Blocks implements BlockListRepository {
  _Blocks(List<String> names) : people = names.map(_person).toList();

  final List<BlockedPerson> people;
  AppException? failure;
  final log = <String>[];

  static BlockedPerson _person(String name) => BlockedPerson(
    userId: name,
    displayName: name,
    username: name.toLowerCase(),
    blockedAt: harnessNow,
  );

  @override
  Future<ListPage<BlockedPerson>> blockedPeople({String? cursor}) async =>
      ListPage([...people]);

  @override
  Future<void> unblock(String userId) async {
    log.add(userId);
    if (failure case final failure?) throw failure;
    people.removeWhere((one) => one.userId == userId);
  }
}

final class _Links implements ExternalLinkOpener {
  final opened = <Uri>[];
  var works = true;

  @override
  Future<bool> open(Uri url) async {
    opened.add(url);
    return works;
  }

  @override
  Future<bool> openChecked(Uri url) => open(url);
}

void main() {
  late FakeProfileRepository profile;
  late _Blocks blocks;
  late _Links links;
  late List<Object> events;
  final config = AppConfig.fromValues();

  setUpAll(loadFonts);
  setUp(() {
    profile = FakeProfileRepository(isVisible: true);
    blocks = _Blocks(['Rohan', 'Sarita']);
    links = _Links();
    events = [];
  });

  VoidCallback note(String what) =>
      () => events.add(what);

  Widget page() => PrivacyPage(
    onOpen: events.add,
    onBlocked: note('blocked'),
    onBack: note('back'),
    onSessionEnded: note('ended'),
  );
  Widget blocked() => BlockedPage(
    onBack: note('back'),
    onFinishProfile: note('finish'),
    onSessionEnded: note('ended'),
  );

  Future<void> show(WidgetTester tester, Widget page, [Look? look]) => showPage(
    tester,
    page,
    isDark: look?.isDark ?? false,
    scale: look?.scale ?? 1,
    size: look?.size ?? const Size(390, 844),
    overrides: [
      profileRepositoryProvider.overrideWithValue(profile),
      ownNamesProvider.overrideWith(
        (ref) async =>
            const AccountNames(displayName: 'Aayush', username: 'aayush.c'),
      ),
      blockListRepositoryProvider.overrideWithValue(blocks),
      externalLinkOpenerProvider.overrideWithValue(links),
      appConfigProvider.overrideWithValue(config),
    ],
  );

  checkLooks({
    'privacy': page,
    'privacy of a hidden profile': () {
      profile.isVisible = false;
      return page();
    },
    'blocked people': blocked,
    'nobody blocked': () {
      blocks.people.clear();
      return blocked();
    },
  }, show);

  group('privacy', () {
    testWidgets('hides the profile after a question', (tester) async {
      await show(tester, page());
      await press(tester, find.text('Hide'));
      expect(profile.log, isEmpty);
      await press(tester, find.text('Hide my profile'));
      expect(profile.log, ['hide']);
      expect(find.text('You are hidden'), findsOneWidget);
      await press(tester, find.text('Show'));
      expect(events.single, isA<ShowPart>());
    });

    testWidgets('names whom the person blocked', (tester) async {
      await show(tester, page());
      expect(find.text('Rohan and 1 more'), findsOneWidget);
      await press(tester, find.text('Blocked people'));
      expect(events, ['blocked']);
    });

    testWidgets('opens the legal pages, and says when it cannot', (
      tester,
    ) async {
      await show(tester, page());
      await press(tester, find.text('Privacy Policy'));
      links.works = false;
      await press(tester, find.text('Terms of Service'));
      expect(links.opened, [config.privacyPolicyUrl, config.termsOfServiceUrl]);
      expect(find.textContaining("Couldn't open the page"), findsOneWidget);
    });
  });

  group('blocked people', () {
    testWidgets('are unblocked after a question', (tester) async {
      await show(tester, blocked());
      await press(tester, find.text('Unblock').first);
      await press(tester, find.text('Keep blocked'));
      expect(blocks.log, isEmpty);
      await press(tester, find.text('Unblock').first);
      await press(tester, find.text('Unblock').last);
      expect(blocks.log, ['Rohan']);
      expect(find.text('Rohan is unblocked'), findsOneWidget);
      expect(find.text('Rohan'), findsNothing);

      await press(tester, find.text('Unblock'));
      await press(tester, find.text('Unblock').last);
      expect(find.text('Nobody blocked'), findsOneWidget);
    });

    testWidgets('stay when it fails', (tester) async {
      await show(tester, blocked());
      blocks.failure = const AppException(AppFailure.networkUnavailable);
      await press(tester, find.text('Unblock').first);
      await press(tester, find.text('Unblock').last);
      expect(find.text('Rohan'), findsOneWidget);
      expect(find.textContaining("You're offline"), findsOneWidget);
    });
  });
}
