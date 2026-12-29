import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/registration/domain/username_availability.dart';
import 'package:we_can/features/users/data/demo_account_names_repository.dart';
import 'package:we_can/features/users/domain/account_names.dart';
import 'package:we_can/features/users/domain/account_names_repository.dart';
import 'package:we_can/features/users/presentation/names/change_name_page.dart';
import 'package:we_can/features/users/presentation/names/change_username_page.dart';
import 'package:we_can/features/users/presentation/names/name_kind.dart';
import 'package:we_can/features/users/presentation/names/names_page.dart';
import 'package:we_can/features/users/presentation/users_providers.dart';

import '../discovery/page_harness.dart';

final class _Names implements AccountNamesRepository {
  AccountNames kept = DemoAccountNamesRepository.sample;
  AppException? failure;
  AppException? refusal;
  Future<UsernameAvailability> Function(String username) answer = (_) async =>
      UsernameAvailability.available;
  final log = <String>[];

  @override
  Future<AccountNames> names() async {
    log.add('read');
    if (failure case final failure?) throw failure;
    return kept;
  }

  Future<void> _change(String what) async {
    log.add(what);
    if (refusal case final refusal?) throw refusal;
  }

  @override
  Future<void> changeDisplayName(String name) => _change('name $name');

  @override
  Future<void> changeUsername(String username) => _change('username $username');

  @override
  Future<UsernameAvailability> checkUsername(
    String username, {
    Future<void>? cancel,
  }) {
    log.add('check $username');
    return answer(username);
  }
}

AppException _refusal(String code) =>
    AppException(AppFailure.validation, statusCode: 409, code: code);

void main() {
  late _Names names;
  late List<Object> events;
  late DateTime now;

  setUpAll(loadFonts);

  setUp(() {
    names = _Names();
    events = [];
    now = harnessNow;
  });

  VoidCallback note(String what) =>
      () => events.add(what);

  Widget list() => NamesPage(
    onChange: (kind, _) => events.add(kind),
    onBack: note('back'),
    onSessionEnded: note('ended'),
  );

  Widget name([AccountNames names = DemoAccountNamesRepository.sample]) =>
      ChangeNamePage(
        names: names,
        onClose: note('close'),
        onSessionEnded: note('ended'),
      );

  Widget username([AccountNames names = DemoAccountNamesRepository.sample]) =>
      ChangeUsernamePage(
        names: names,
        onClose: note('close'),
        onSessionEnded: note('ended'),
      );

  Future<void> show(
    WidgetTester tester,
    Widget page, {
    bool isDark = false,
    double scale = 1,
    Size size = const Size(390, 844),
  }) => showPage(
    tester,
    page,
    isDark: isDark,
    scale: scale,
    size: size,
    clock: () => now,
    overrides: [accountNamesRepositoryProvider.overrideWithValue(names)],
  );

  Future<void> tap(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label).last);
    await tester.tap(find.text(label).last);
    await tester.pumpAndSettle();
  }

  /// Types and waits until the check has answered.
  Future<void> type(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
  }

  bool canSave(WidgetTester tester) =>
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Save'))
          .onPressed !=
      null;

  const takenAway = AccountNames(
    displayName: 'WeCan user',
    username: 'user_3f9a',
    needsDisplayName: true,
    needsUsername: true,
  );

  for (final look in looks) {
    group('fits ${look.name}', () {
      for (final (what, page, kept) in [
        ('both names', list(), DemoAccountNamesRepository.sample),
        ('a name that was taken away', list(), takenAway),
        ('the name', name(), DemoAccountNamesRepository.sample),
        ('the username', username(), DemoAccountNamesRepository.sample),
      ]) {
        testWidgets(what, (tester) async {
          names.kept = kept;
          await show(
            tester,
            page,
            isDark: look.isDark,
            scale: look.scale,
            size: look.size,
          );
          expect(tester.takeException(), isNull);
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await tester.pumpWidget(const SizedBox());
        });
      }
    });
  }

  testWidgets('a name that must wait says until when', (tester) async {
    names.kept = AccountNames(
      displayName: 'Aayush',
      username: 'aayush.c',
      usernameFrom: DateTime.utc(2027, 1, 27, 20),
    );
    await show(tester, list());
    // Already the next day in Nepal.
    expect(find.text('You can change it again on 28 January.'), findsOneWidget);
    await tap(tester, 'Change');
    expect(events, [NameKind.displayName]);
  });

  testWidgets('names the team took away are chosen one by one', (tester) async {
    names.kept = takenAway;
    await show(tester, list());
    await tap(tester, 'Choose a name');
    expect(events, [NameKind.displayName]);
    await tester.pumpWidget(const SizedBox());
    await show(tester, name(takenAway));
    expect(find.text('WeCan user'), findsNothing);
  });

  testWidgets('the list tries again', (tester) async {
    names.failure = const AppException(AppFailure.networkUnavailable);
    await show(tester, list());
    names.failure = null;
    await tap(tester, 'Try again');
    expect(find.text('@aayush.c'), findsOneWidget);
  });

  testWidgets('the list ends with the session', (tester) async {
    names.failure = const AppException(AppFailure.unauthorized);
    await show(tester, list());
    expect(events, contains('ended'));
  });

  group('the name', () {
    testWidgets('is saved without spaces around it', (tester) async {
      await show(tester, name());
      expect(canSave(tester), isFalse);
      await type(tester, ' Aayush C ');
      await tap(tester, 'Save');
      expect(names.log, ['name Aayush C']);
      expect(events, ['close']);
    });

    testWidgets('says when it is not allowed', (tester) async {
      names.refusal = _refusal('name_not_allowed');
      await show(tester, name());
      await type(tester, 'WeCan Support');
      await tap(tester, 'Save');
      expect(find.text("This name isn't allowed."), findsOneWidget);
      expect(canSave(tester), isFalse);
      await type(tester, 'Aayush C');
      expect(canSave(tester), isTrue);
    });

    testWidgets('that changed elsewhere leads back', (tester) async {
      names.refusal = _refusal('change_too_soon');
      await show(tester, name());
      await type(tester, 'Aayush C');
      await tap(tester, 'Save');
      expect(events, ['close']);
    });

    testWidgets('stays when there is no connection', (tester) async {
      names.refusal = const AppException(AppFailure.networkUnavailable);
      await show(tester, name());
      await type(tester, 'Aayush C');
      await tap(tester, 'Save');
      expect(events, isEmpty);
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text('Aayush C'), findsOneWidget);
    });
  });

  group('the username', () {
    testWidgets('is checked, confirmed and saved', (tester) async {
      await show(tester, username());
      expect(canSave(tester), isFalse);
      await type(tester, 'Aayush.Rides');
      expect(names.log, ['check aayush.rides']);
      expect(find.text('@aayush.rides is available'), findsOneWidget);
      await tap(tester, 'Save');
      expect(find.textContaining('again on 26 January'), findsOneWidget);
      await tap(tester, 'Keep @aayush.c');
      expect(names.log, hasLength(1));
      await tap(tester, 'Save');
      await tap(tester, 'Change username');
      expect(names.log.last, 'username aayush.rides');
      expect(events, ['close']);
    });

    testWidgets('breaks a rule before anybody is asked', (tester) async {
      await show(tester, username());
      await type(tester, 'aayush-c');
      expect(find.text('Use only letters, numbers, _ and .'), findsOneWidget);
      await type(tester, 'aayush.c');
      expect(names.log, isEmpty);
      expect(canSave(tester), isFalse);
    });

    testWidgets('only the last answer counts', (tester) async {
      final slow = Completer<UsernameAvailability>();
      names.answer = (username) => username == 'aayush.one'
          ? slow.future
          : Future.value(UsernameAvailability.taken);
      await show(tester, username());
      await type(tester, 'aayush.one');
      await type(tester, 'aayush.two');
      slow.complete(UsernameAvailability.available);
      await tester.pumpAndSettle();
      expect(find.text('Already taken. Try another one.'), findsOneWidget);
      expect(canSave(tester), isFalse);
    });

    testWidgets('pauses when asked to slow down', (tester) async {
      names.answer = (_) async => throw const AppException(
        AppFailure.rateLimited,
        retryAfter: Duration(seconds: 10),
      );
      await show(tester, username());
      await type(tester, 'aayush.one');
      await type(tester, 'aayush.two');
      expect(names.log, ['check aayush.one']);
      names.answer = (_) async => UsernameAvailability.available;
      now = now.add(const Duration(seconds: 11));
      await tester.pump(const Duration(seconds: 11));
      await tester.pumpAndSettle();
      expect(names.log.last, 'check aayush.two');
      expect(canSave(tester), isTrue);
    });

    testWidgets('that was just taken says so', (tester) async {
      names.refusal = _refusal('username_unavailable');
      await show(tester, username());
      await type(tester, 'aayush.rides');
      await tap(tester, 'Save');
      await tap(tester, 'Change username');
      expect(find.text('Already taken. Try another one.'), findsOneWidget);
      expect(events, isEmpty);
    });
  });

  test('the demo keeps to the waiting times', () async {
    final demo = DemoAccountNamesRepository(
      clock: () => now,
      delay: Duration.zero,
    );
    Matcher refused(String code) => throwsA(
      isA<AppException>().having((error) => error.code, 'code', code),
    );
    await expectLater(
      demo.changeUsername('priya'),
      refused('username_unavailable'),
    );
    await demo.changeUsername('aayush.rides');
    await demo.changeUsername('aayush.rides');
    await expectLater(
      demo.changeUsername('aayush.runs'),
      refused('change_too_soon'),
    );
    now = now.add(AccountNames.usernameStays);
    await demo.changeUsername('aayush.runs');
    expect((await demo.names()).username, 'aayush.runs');
  });
}
