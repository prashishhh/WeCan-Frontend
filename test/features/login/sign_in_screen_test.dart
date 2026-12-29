import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_theme.dart';
import 'package:we_can/features/login/domain/account.dart';
import 'package:we_can/features/login/domain/identity_check.dart';
import 'package:we_can/features/login/domain/login_repository.dart';
import 'package:we_can/features/login/domain/password_reset_requested.dart';
import 'package:we_can/features/login/domain/sign_in_cancelled.dart';
import 'package:we_can/features/login/domain/sign_up_needed.dart';
import 'package:we_can/features/login/presentation/login_providers.dart';
import 'package:we_can/features/login/presentation/sign_in/sign_in_args.dart';
import 'package:we_can/features/login/presentation/sign_in/sign_in_controller.dart';
import 'package:we_can/features/login/presentation/sign_in/sign_in_screen.dart';
import 'package:we_can/features/login/presentation/signed_in/signed_in_screen.dart';
import 'package:we_can/features/registration/domain/identity_provider.dart';
import 'package:we_can/features/registration/domain/provider_handoff.dart';

/// Answers each call from a queue: null for success, otherwise the error.
final class _FakeLogin implements LoginRepository {
  final signInResults = <Object?>[];
  final hints = <String?>[];
  final providers = <IdentityProvider?>[];
  Object? accountResult = const Account(id: 'u1', displayName: 'Alex');
  var signedOut = false;

  @override
  Future<void> signIn({String? loginHint, IdentityProvider? provider}) async {
    hints.add(loginHint);
    providers.add(provider);
    final result = signInResults.removeAt(0);
    if (result != null) throw result;
  }

  @override
  Future<bool> hasSession() async => true;

  @override
  Future<Account> currentAccount() async {
    final result = accountResult;
    if (result is Account) return result;
    throw result!;
  }

  @override
  Future<IdentityCheck> confirmIdentity() async => IdentityCheck.confirmed;

  @override
  Future<void> signOut() async => signedOut = true;
}

void main() {
  late _FakeLogin login;
  late int cancelled;
  late int signedIn;

  setUp(() {
    login = _FakeLogin();
    cancelled = 0;
    signedIn = 0;
  });

  Future<void> pump(WidgetTester tester, Widget home) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [loginRepositoryProvider.overrideWithValue(login)],
        child: MaterialApp(
          theme: AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: home,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  final resetHints = <String?>[];
  final handoffs = <ProviderHandoff>[];

  Widget signIn(SignInArgs args) => SignInScreen(
    args: args,
    onCancelled: () => cancelled++,
    onSignedIn: () => signedIn++,
    onForgotPassword: (hint) => resetHints.add(hint),
    onSignUpNeeded: handoffs.add,
  );

  testWidgets('a returning person is welcomed back, then sent home', (
    tester,
  ) async {
    login.signInResults.add(null);
    await pump(tester, signIn(const SignInArgs(loginHint: 'a@b.test')));
    expect(login.hints, ['a@b.test']);
    expect(find.text('Welcome back'), findsOneWidget);
    expect(signedIn, 0);
    await tester.pump(SignInController.welcomeHold);
    expect(signedIn, 1);
  });

  testWidgets('a new account is welcomed to WeCan', (tester) async {
    login.signInResults.add(null);
    await pump(tester, signIn(const SignInArgs(firstTime: true)));
    expect(find.text('Welcome to'), findsOneWidget);
    await tester.pump(SignInController.welcomeHold);
  });

  testWidgets('closing the page goes back', (tester) async {
    login.signInResults.add(const SignInCancelled());
    await pump(tester, signIn(const SignInArgs()));
    expect(cancelled, 1);
    expect(find.textContaining('Welcome'), findsNothing);
  });

  testWidgets('Forgot password on the page opens the reset', (tester) async {
    login.signInResults.add(const PasswordResetRequested(loginHint: 'a@b.com'));
    await pump(tester, signIn(const SignInArgs()));
    expect(resetHints, ['a@b.com']);
    expect(cancelled, 0);
    expect(signedIn, 0);
  });

  testWidgets('a new person from Apple or Google goes to sign-up', (
    tester,
  ) async {
    const handoff = ProviderHandoff(code: 'r1', verifier: 'v1');
    login.signInResults.add(const SignUpNeeded(handoff));
    await pump(tester, signIn(const SignInArgs()));
    expect(handoffs, [handoff]);
    expect(cancelled, 0);
    expect(signedIn, 0);
  });

  testWidgets('a retry goes back to the same provider', (tester) async {
    login.signInResults.addAll([const AppException(AppFailure.server), null]);
    await pump(
      tester,
      signIn(const SignInArgs(provider: IdentityProvider.apple)),
    );
    await tester.tap(find.text('Try again'));
    await tester.pump();
    await tester.pump();
    expect(login.providers, [IdentityProvider.apple, IdentityProvider.apple]);
    await tester.pump(SignInController.welcomeHold);
  });

  testWidgets('a failure explains itself and can be retried', (tester) async {
    login.signInResults.addAll([
      const AppException(AppFailure.rateLimited, statusCode: 429),
      null,
    ]);
    await pump(tester, signIn(const SignInArgs()));
    expect(find.text("Couldn't sign you in"), findsOneWidget);
    expect(
      find.text('Too many attempts. Try again in a moment.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Try again'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Welcome back'), findsOneWidget);
    await tester.pump(SignInController.welcomeHold);
  });

  group('Home', () {
    late int out;
    late int ended;

    Widget home() =>
        SignedInScreen(onSignedOut: () => out++, onSessionEnded: () => ended++);

    setUp(() {
      out = 0;
      ended = 0;
    });

    testWidgets('greets the person and signs out', (tester) async {
      await pump(tester, home());
      expect(find.text('Hi, Alex'), findsOneWidget);
      await tester.tap(find.text('Sign out'));
      await tester.pump();
      await tester.pump();
      expect(login.signedOut, isTrue);
      expect(out, 1);
    });

    testWidgets('an ended session leaves home', (tester) async {
      login.accountResult = const AppException(
        AppFailure.unauthorized,
        statusCode: 401,
      );
      await pump(tester, home());
      expect(ended, 1);
    });
  });
}
