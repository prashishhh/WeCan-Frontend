import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/users/domain/account_deletion.dart';
import 'package:we_can/features/users/domain/account_leaving_repository.dart';
import 'package:we_can/features/users/domain/account_names.dart';
import 'package:we_can/features/users/presentation/leaving/delete_account_page.dart';
import 'package:we_can/features/users/presentation/leaving/farewell_page.dart';
import 'package:we_can/features/users/presentation/leaving/take_break_page.dart';
import 'package:we_can/features/users/presentation/users_providers.dart';

import '../discovery/page_harness.dart';

final class _Leaving implements AccountLeavingRepository {
  final refusals = <AppException>[];
  final log = <String>[];

  void _send(String what) {
    log.add(what);
    if (refusals.isNotEmpty) throw refusals.removeAt(0);
  }

  @override
  Future<void> takeBreak() async => _send('break');

  @override
  Future<AccountDeletion> deleteAccount() async {
    _send('delete');
    return AccountDeletion(deletesAt: harnessNow.add(AccountDeletion.wait));
  }
}

const _notRecent = AppException(
  AppFailure.forbidden,
  statusCode: 403,
  code: 'recent_sign_in_required',
);

void main() {
  late _Leaving leaving;
  late List<String> events;

  setUpAll(loadFonts);
  setUp(() {
    leaving = _Leaving();
    events = [];
  });

  VoidCallback note(String what) =>
      () => events.add(what);

  Future<bool> confirm() async {
    events.add('confirm');
    return true;
  }

  Widget takeBreak() => TakeBreakPage(
    onStarted: note('started'),
    onConfirmIdentity: confirm,
    onBack: note('back'),
    onSessionEnded: note('ended'),
  );
  Widget delete() => DeleteAccountPage(
    onDeleted: (deletion, name) => events.add('deleted $name'),
    onBreak: note('break'),
    onConfirmIdentity: confirm,
    onBack: note('back'),
    onSessionEnded: note('ended'),
  );
  Widget goodbye({String? name = 'Aayush', bool needsAppleStep = false}) =>
      FarewellPage.forDeletion(
        deletion: AccountDeletion(
          deletesAt: harnessNow.add(AccountDeletion.wait),
          needsAppleStep: needsAppleStep,
        ),
        name: name,
        onDone: note('done'),
      );

  Future<void> show(WidgetTester tester, Widget page, [Look? look]) => showPage(
    tester,
    page,
    isDark: look?.isDark ?? false,
    scale: look?.scale ?? 1,
    size: look?.size ?? const Size(390, 844),
    overrides: [
      accountLeavingRepositoryProvider.overrideWithValue(leaving),
      accountNamesProvider.overrideWith(
        (ref) async =>
            const AccountNames(displayName: 'Aayush', username: 'aayush.c'),
      ),
    ],
  );

  Future<void> sayYes(WidgetTester tester) async {
    await press(tester, find.text('Delete my account'));
    await press(tester, find.text('Delete my account').last);
  }

  checkLooks({
    'a break': takeBreak,
    'deleting': delete,
    'the end of a break page': () =>
        FarewellPage.forBreak(onDone: note('done')),
    'goodbye': goodbye,
    'goodbye with a step for Apple': () => goodbye(needsAppleStep: true),
  }, show);

  testWidgets('a break starts, or says that it did not', (tester) async {
    leaving.refusals.add(const AppException(AppFailure.server));
    await show(tester, takeBreak());
    await press(tester, find.text('Take a break').last);
    expect(find.text('Your break did not start. Try again.'), findsOneWidget);
    expect(events, isEmpty);
    // The message lies over the button for a while.
    await tester.pump(const Duration(seconds: 5));
    await press(tester, find.text('Take a break').last);
    expect(events, ['started']);
  });

  group('deleting', () {
    testWidgets('names the day and asks first', (tester) async {
      await show(tester, delete());
      expect(find.text('On 26 January'), findsOneWidget);
      await press(tester, find.text('Delete my account'));
      await press(tester, find.text('Keep it'));
      expect(leaving.log, isEmpty);
      await sayYes(tester);
      expect(events, ['deleted Aayush']);
    });

    testWidgets('asks who it is, then goes on', (tester) async {
      leaving.refusals.add(_notRecent);
      await show(tester, delete());
      await sayYes(tester);
      expect(find.text('Is it you?'), findsOneWidget);
      await press(tester, find.text('Sign in'));
      expect(events, ['confirm', 'deleted Aayush']);
      expect(leaving.log, ['delete', 'delete']);
    });

    testWidgets('deletes nothing when that is cancelled', (tester) async {
      leaving.refusals.add(_notRecent);
      await show(tester, delete());
      await sayYes(tester);
      await press(tester, find.text('Cancel'));
      expect(events, isEmpty);
      expect(leaving.log, ['delete']);
    });

    testWidgets('says when it did not work', (tester) async {
      leaving.refusals.addAll(const [
        AppException(AppFailure.server),
        AppException(AppFailure.networkUnavailable),
        AppException(AppFailure.unauthorized),
      ]);
      await show(tester, delete());
      await sayYes(tester);
      expect(
        find.text('Your account was not deleted. Try again.'),
        findsOneWidget,
      );
      await sayYes(tester);
      expect(find.textContaining("You're offline"), findsOneWidget);
      await sayYes(tester);
      expect(events, ['ended']);
    });

    testWidgets('says what is kept, and offers a break', (tester) async {
      await show(tester, delete());
      await press(tester, find.text('What we have to keep'));
      expect(find.textContaining('90 days'), findsOneWidget);
      await press(tester, find.text('Close'));
      await press(tester, find.text('Take a break instead'));
      expect(events, ['break']);
    });
  });

  testWidgets('goodbye works without a name', (tester) async {
    await show(tester, goodbye(name: null));
    expect(find.bySemanticsLabel('Goodbye, for now'), findsOneWidget);
    expect(find.textContaining('26 January'), findsOneWidget);
    await press(tester, find.text('Done'));
    expect(events, ['done']);
  });
}
