import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/core/time/clock.dart';
import 'package:we_can/design_system/theme/app_theme.dart';
import 'package:we_can/features/login/domain/password_reset_repository.dart';
import 'package:we_can/features/login/domain/reset_code_sent.dart';
import 'package:we_can/features/login/presentation/login_providers.dart';
import 'package:we_can/features/login/presentation/reset/new_password_screen.dart';
import 'package:we_can/features/login/presentation/reset/password_strength.dart';
import 'package:we_can/features/login/presentation/reset/reset_code_screen.dart';
import 'package:we_can/features/login/presentation/reset/reset_login.dart';
import 'package:we_can/features/login/presentation/reset/reset_start_screen.dart';

/// Records calls and answers each with the next queued result, where a
/// result is either a value or an [AppException] to throw.
final class _FakeReset implements PasswordResetRepository {
  final starts = <String>[];
  final codes = <String>[];
  final passwords = <String>[];
  final startAnswers = <Object>[];
  final verifyAnswers = <Object?>[];
  final passwordAnswers = <Object?>[];
  var forgets = 0;

  static const sent = ResetCodeSent(
    resetId: 'r1',
    maskedDestination: 'a•••@b.com',
    channel: ResetChannel.email,
    codeLifetime: Duration(minutes: 10),
    resendAfter: Duration(seconds: 60),
  );

  static T _next<T>(List<Object?> answers) {
    final answer = answers.isEmpty ? null : answers.removeAt(0);
    if (answer is AppException) throw answer;
    return answer as T;
  }

  @override
  Future<ResetCodeSent> start(String login) async {
    starts.add(login);
    return startAnswers.isEmpty ? sent : _next(startAnswers);
  }

  @override
  Future<void> verifyCode({
    required String resetId,
    required String code,
  }) async {
    codes.add(code);
    _next<Object?>(verifyAnswers);
  }

  @override
  Future<void> setPassword(String password) async {
    passwords.add(password);
    _next<Object?>(passwordAnswers);
  }

  @override
  void forget() => forgets++;
}

AppException _problem(String code, {int status = 400}) => AppException(
  status == 503 ? AppFailure.server : AppFailure.validation,
  statusCode: status,
  code: code,
);

void main() {
  late _FakeReset reset;
  late DateTime now;
  late List<String?> signedIn;

  setUp(() {
    reset = _FakeReset();
    now = DateTime(2027);
    signedIn = [];
  });

  Future<void> open(WidgetTester tester, {String? hint}) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => ResetStartScreen(
            loginHint: hint,
            onBack: () {},
            onCodeSent: () => context.push('/code'),
          ),
        ),
        GoRoute(
          path: '/code',
          builder: (context, _) => ResetCodeScreen(
            onBack: context.pop,
            onVerified: () => context.pushReplacement('/password'),
          ),
        ),
        GoRoute(
          path: '/password',
          builder: (context, _) => NewPasswordScreen(
            onBack: context.pop,
            onResetExpired: context.pop,
            onPasswordChanged: signedIn.add,
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          passwordResetRepositoryProvider.overrideWithValue(reset),
          clockProvider.overrideWithValue(() => now),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapButton(WidgetTester tester, String label) async {
    await tester.tap(find.widgetWithText(FilledButton, label));
    await tester.pumpAndSettle();
  }

  Future<void> toCode(WidgetTester tester) async {
    await open(tester, hint: 'a@b.com');
    await tapButton(tester, 'Send code');
  }

  Future<void> toPassword(WidgetTester tester) async {
    await toCode(tester);
    await tester.enterText(find.byType(TextField), '123456');
    await tester.pumpAndSettle();
  }

  group('what was typed', () {
    test('reads emails and +977 numbers', () {
      expect(resetLogin(' a@b.com '), 'a@b.com');
      expect(resetLogin('9841234567'), '+9779841234567');
      expect(resetLogin('+977 984-1234567'), '+9779841234567');
      expect(resetLogin('12'), isNull);
      expect(resetLogin('a@b'), isNull);
      expect(resetLogin(''), isNull);
    });

    test('rates length and words', () {
      expect(PasswordStrength.of('short'), PasswordStrength.tooShort);
      expect(PasswordStrength.of('abcdefghijklmno'), PasswordStrength.good);
      expect(PasswordStrength.of('river stone lamp'), PasswordStrength.strong);
    });
  });

  testWidgets('the hint is prefilled and the code is promised vaguely', (
    tester,
  ) async {
    await open(tester, hint: '+9779841234567');
    expect(find.text('Reset your password'), findsOneWidget);
    expect(find.text('+9779841234567'), findsOneWidget);
    await tapButton(tester, 'Send code');

    expect(reset.starts, ['+9779841234567']);
    expect(find.text('Enter the code'), findsOneWidget);
    expect(
      find.text('If an account exists, we sent a code to a•••@b.com on email.'),
      findsOneWidget,
    );
  });

  testWidgets('an unusable entry stays on the first screen', (tester) async {
    await open(tester, hint: 'nope');
    await tapButton(tester, 'Send code');
    expect(reset.starts, isEmpty);
    expect(find.textContaining('Enter an email address'), findsOneWidget);
  });

  testWidgets('a delivery outage is explained', (tester) async {
    reset.startAnswers.add(_problem('delivery_unavailable', status: 503));
    await open(tester, hint: 'a@b.com');
    await tapButton(tester, 'Send code');
    expect(find.text("We couldn't send the code right now."), findsOneWidget);
    expect(find.text('Reset your password'), findsOneWidget);
  });

  testWidgets('a wrong code empties the boxes', (tester) async {
    reset.verifyAnswers.add(_problem('invalid_or_expired_code'));
    await toCode(tester);
    await tester.enterText(find.byType(TextField), '111111');
    await tester.pumpAndSettle();
    expect(find.text('Wrong or expired code.'), findsOneWidget);
    expect(reset.codes, ['111111']);
    expect(find.text('Enter the code'), findsOneWidget);
  });

  testWidgets('Paste code reads the clipboard once and checks the code', (
    tester,
  ) async {
    var reads = 0;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method != 'Clipboard.getData') return null;
        reads++;
        return {'text': '654 321'};
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await toCode(tester);
    expect(reads, 0);
    await tester.tap(find.text('Paste code'));
    await tester.pumpAndSettle();
    expect(reads, 1);
    expect(reset.codes, ['654321']);
    expect(find.text('Choose a new password'), findsOneWidget);
  });

  testWidgets('Resend sends to the same login after the wait', (tester) async {
    await toCode(tester);
    expect(find.text('Resend in 1:00'), findsOneWidget);
    now = now.add(const Duration(seconds: 61));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Resend code'));
    await tester.pumpAndSettle();
    expect(reset.starts, ['a@b.com', 'a@b.com']);
    expect(find.text('We sent a new code.'), findsOneWidget);
  });

  testWidgets('a common password keeps the screen; then it changes', (
    tester,
  ) async {
    reset.passwordAnswers.add(_problem('password_blocked'));
    await toPassword(tester);
    expect(find.text('Choose a new password'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'password123456789');
    await tester.pump();
    await tapButton(tester, 'Change password');
    expect(
      find.text('This password is too common, pick another.'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextField), 'river stone lamp');
    await tester.pump();
    expect(find.text('Strong password'), findsOneWidget);
    await tapButton(tester, 'Change password');
    expect(find.text('Password changed!'), findsOneWidget);
    expect(find.textContaining('signed out on all devices'), findsOneWidget);
    expect(reset.passwords, ['password123456789', 'river stone lamp']);

    await tester.pump(NewPasswordScreen.doneHold);
    expect(signedIn, ['a@b.com']);
  });

  testWidgets('an expired reset starts again at the first screen', (
    tester,
  ) async {
    reset.passwordAnswers.add(_problem('invalid_or_expired_reset_token'));
    await toPassword(tester);
    await tester.enterText(find.byType(TextField), 'river stone lamp');
    await tester.pump();
    await tapButton(tester, 'Change password');
    expect(find.text('Reset your password'), findsOneWidget);
    expect(find.text('This reset expired, start again.'), findsOneWidget);
    expect(find.text('a@b.com'), findsOneWidget);
  });

  testWidgets('the reset token is dropped when the reset is left', (
    tester,
  ) async {
    await toPassword(tester);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(reset.forgets, greaterThan(0));
  });
}
