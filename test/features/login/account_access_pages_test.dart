import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/login/data/demo_account_access.dart';
import 'package:we_can/features/login/domain/sign_in_methods.dart';
import 'package:we_can/features/login/presentation/devices/devices_page.dart';
import 'package:we_can/features/login/presentation/login_providers.dart';
import 'package:we_can/features/login/presentation/methods/add_password_page.dart';
import 'package:we_can/features/login/presentation/methods/sign_in_methods_page.dart';
import 'package:we_can/features/registration/domain/identity_provider.dart';

import '../discovery/page_harness.dart';

const _both = SignInMethods(
  hasPassword: true,
  providers: [IdentityProvider.google],
);
const _onlyGoogle = SignInMethods(
  hasPassword: false,
  providers: [IdentityProvider.google],
);

void main() {
  late DemoAccountAccess access;
  late List<String> events;
  late bool isRecent;
  late bool isOwner;

  DemoAccountAccess demo(SignInMethods methods, {String device = 'iPhone'}) =>
      DemoAccountAccess(
        clock: () => harnessNow,
        isRecentlySignedIn: () => isRecent,
        delay: Duration.zero,
        methods: methods,
        device: device,
      );

  setUpAll(loadFonts);
  setUp(() {
    isRecent = true;
    isOwner = true;
    access = demo(_both);
    events = [];
  });

  VoidCallback note(String what) =>
      () => events.add(what);

  Future<bool> confirm() async {
    events.add('confirm');
    return isRecent = isOwner;
  }

  Widget methods() => SignInMethodsPage(
    onAddPassword: note('add'),
    onChangePassword: note('change'),
    onDevices: note('devices'),
    onConfirmIdentity: confirm,
    onBack: note('back'),
    onSessionEnded: note('ended'),
  );
  Widget password() => AddPasswordPage(
    onConfirmIdentity: confirm,
    onClose: note('close'),
    onSessionEnded: note('ended'),
  );
  Widget devices() => DevicesPage(
    onConfirmIdentity: confirm,
    onBack: note('back'),
    onSessionEnded: note('ended'),
  );

  Future<void> show(WidgetTester tester, Widget page, [Look? look]) => showPage(
    tester,
    page,
    isDark: look?.isDark ?? false,
    scale: look?.scale ?? 1,
    size: look?.size ?? const Size(390, 844),
    overrides: [
      sessionRepositoryProvider.overrideWithValue(access),
      signInMethodsRepositoryProvider.overrideWithValue(access),
    ],
  );

  checkLooks({
    'the ways in': methods,
    'only Google': () {
      access = demo(_onlyGoogle);
      return methods();
    },
    'adding a password': password,
    'the devices': devices,
  }, show);

  group('the ways in', () {
    testWidgets('change the password with a code', (tester) async {
      await show(tester, methods());
      expect(find.text('This iPhone and 1 more'), findsOneWidget);
      await press(tester, find.text('Change'));
      expect(events, isEmpty);
      await press(tester, find.text('Send the code'));
      expect(events, ['change']);
    });

    testWidgets('remove Google after a question', (tester) async {
      await show(tester, methods());
      await press(tester, find.text('Remove'));
      expect(
        find.text('From then on you sign in with your password.'),
        findsOneWidget,
      );
      await press(tester, find.text('Remove Google'));
      expect(find.text('Google is removed'), findsOneWidget);
      expect((await tester.runAsync(access.methods))!.providers, isEmpty);
    });

    testWidgets('never remove the only one', (tester) async {
      access = demo(_onlyGoogle);
      await show(tester, methods());
      await press(tester, find.text('Remove'));
      expect(find.text('Add a password first'), findsOneWidget);
      await press(tester, find.text('Add a password'));
      expect(events, ['add']);
    });

    testWidgets('ask who it is, then go on', (tester) async {
      isRecent = false;
      await show(tester, methods());
      await press(tester, find.text('Remove'));
      await press(tester, find.text('Remove Google'));
      expect(find.text('Is it you?'), findsOneWidget);
      await press(tester, find.text('Sign in'));
      expect(events, ['confirm']);
      expect(find.text('Google is removed'), findsOneWidget);
    });

    testWidgets('change nothing for anybody else', (tester) async {
      isRecent = false;
      isOwner = false;
      await show(tester, methods());
      await press(tester, find.text('Remove'));
      await press(tester, find.text('Remove Google'));
      await press(tester, find.text('Sign in'));
      expect(find.text('Google is removed'), findsNothing);
      expect((await tester.runAsync(access.methods))!.providers, isNotEmpty);
    });
  });

  group('adding a password', () {
    setUp(() => access = demo(_onlyGoogle));

    testWidgets('waits for a long one, and saves it', (tester) async {
      await show(tester, password());
      await tester.enterText(find.byType(TextField), 'short');
      await tester.pumpAndSettle();
      await press(tester, find.text('Save'));
      expect(events, isEmpty);
      await tester.enterText(find.byType(TextField), 'river stone lamp');
      await tester.pumpAndSettle();
      await press(tester, find.text('Save'));
      expect(events, ['close']);
      expect((await tester.runAsync(access.methods))!.hasPassword, isTrue);
    });

    testWidgets('hides it until the person wants to see it', (tester) async {
      await show(tester, password());
      bool isHidden() =>
          tester.widget<TextField>(find.byType(TextField)).obscureText;
      expect(isHidden(), isTrue);
      await press(tester, find.text('Show'));
      expect(isHidden(), isFalse);
      await press(tester, find.text('Hide'));
      expect(isHidden(), isTrue);
    });

    testWidgets('says why one is refused', (tester) async {
      await show(tester, password());
      await tester.enterText(
        find.byType(TextField),
        DemoAccountAccess.commonPassword,
      );
      await tester.pumpAndSettle();
      await press(tester, find.text('Save'));
      expect(find.textContaining('too common'), findsOneWidget);
      expect(events, isEmpty);
    });
  });

  group('the devices', () {
    testWidgets('are signed out one by one', (tester) async {
      await show(tester, devices());
      expect(find.text('This iPhone'), findsOneWidget);
      expect(find.text('Signed in 27 December'), findsOneWidget);
      expect(find.text('Last used yesterday'), findsOneWidget);
      await press(tester, find.text('Sign out'));
      expect(find.text('Sign out the Android device?'), findsOneWidget);
      await press(tester, find.text('Sign out').last);
      expect(find.text('The Android device is signed out'), findsOneWidget);
      expect(find.text('You are signed in nowhere else.'), findsOneWidget);
    });

    testWidgets('may be signed out already', (tester) async {
      await show(tester, devices());
      await tester.runAsync(() => access.signOutDevice('other-phone'));
      await press(tester, find.text('Sign out'));
      await press(tester, find.text('Sign out').last);
      expect(find.text('The Android device is signed out'), findsOneWidget);
    });

    testWidgets('are all signed out at once', (tester) async {
      await show(tester, devices());
      await press(tester, find.text('Sign out everywhere else'));
      await press(tester, find.text('Sign out').last);
      expect(find.text('Every other device is signed out'), findsOneWidget);
      expect(find.text('Sign out everywhere else'), findsNothing);
    });

    testWidgets('without a known name still make a sentence', (tester) async {
      access = demo(_both, device: 'Other device');
      await show(tester, devices());
      expect(find.text('This device'), findsOneWidget);
    });
  });

  test('the demo refuses like the backend', () async {
    isRecent = false;
    Matcher refuses(String code) =>
        throwsA(isA<AppException>().having((e) => e.code, 'code', code));
    await expectLater(
      access.remove(IdentityProvider.google),
      refuses('recent_sign_in_required'),
    );
    isRecent = true;
    await expectLater(
      access.addPassword('river stone lamp'),
      refuses('password_already_set'),
    );
    access = demo(_onlyGoogle);
    await expectLater(
      access.remove(IdentityProvider.google),
      refuses('last_sign_in_method'),
    );
    await expectLater(
      access.addPassword('short'),
      refuses('password_too_short'),
    );
    await expectLater(
      access.signOutDevice('unknown'),
      throwsA(
        isA<AppException>().having(
          (e) => e.failure,
          'failure',
          AppFailure.notFound,
        ),
      ),
    );
  });
}
