import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/core/time/clock.dart';
import 'package:we_can/design_system/theme/app_theme.dart';
import 'package:we_can/design_system/widgets/inputs/paste_code_button.dart';
import 'package:we_can/features/registration/domain/code_verification.dart';
import 'package:we_can/features/registration/domain/registration_channel.dart';
import 'package:we_can/features/registration/presentation/registration_providers.dart';
import 'package:we_can/features/registration/presentation/verify/verify_code_args.dart';
import 'package:we_can/features/registration/presentation/verify/verify_code_screen.dart';

import 'fake_registration_repository.dart';

void main() {
  late FakeRegistrationRepository repository;
  late List<CodeVerified> verified;
  late List<String> signIns;
  late int changes;
  late int expiries;

  setUp(() {
    repository = FakeRegistrationRepository();
    verified = [];
    signIns = [];
    changes = 0;
    expiries = 0;
  });

  Future<void> pumpScreen(
    WidgetTester tester, {
    RegistrationChannel channel = RegistrationChannel.whatsApp,
    int expires = 300,
    int resend = 59,
  }) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          registrationRepositoryProvider.overrideWithValue(repository),
          clockProvider.overrideWithValue(() => tester.binding.clock.now()),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: VerifyCodeScreen(
            args: VerifyCodeArgs(
              delivery: delivery(
                channel: channel,
                expires: expires,
                resend: resend,
              ),
              destination: channel == RegistrationChannel.email
                  ? 'a@b.com'
                  : '+9779841234567',
            ),
            onVerified: verified.add,
            onSignIn: signIns.add,
            onForgotPassword: (_) {},
            onChangeDestination: () => changes++,
            onRegistrationExpired: () => expiries++,
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Finder field() => find.byType(TextField);
  String typed(WidgetTester tester) =>
      tester.widget<TextField>(field()).controller!.text;
  Finder verifyButton() => find.widgetWithText(FilledButton, 'Verify');
  bool verifyEnabled(WidgetTester tester) =>
      tester.widget<FilledButton>(verifyButton()).onPressed != null;

  testWidgets('shows where the code went and waits for six digits', (
    tester,
  ) async {
    await pumpScreen(tester);
    expect(find.text('Enter the code'), findsOneWidget);
    expect(
      find.text('We sent a 6-digit code to +977 98•••••567 on WhatsApp.'),
      findsOneWidget,
    );
    expect(find.text('Resend in 0:59'), findsOneWidget);
    expect(find.text('Change number'), findsOneWidget);
    expect(verifyEnabled(tester), isFalse);

    final input = tester.widget<TextField>(field());
    expect(input.keyboardType, TextInputType.number);
    expect(input.autofillHints, contains(AutofillHints.oneTimeCode));
    await tester.enterText(field(), '12345');
    await tester.pump();
    expect(find.text('5'), findsOneWidget);
    expect(verifyEnabled(tester), isFalse);
    expect(repository.verifiedCodes, isEmpty);
  });

  testWidgets('the sixth digit submits the code with a loading button', (
    tester,
  ) async {
    repository
      ..verifyGate = Completer<void>()
      ..verifyResults.add(
        const CodeVerified(nextStep: 'personalDetails', resumed: false),
      );
    await pumpScreen(tester);
    await tester.enterText(field(), '012345');
    await tester.pump();
    expect(repository.verifiedCodes, ['012345']);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    repository.verifyGate!.complete();
    await tester.pump();
    await tester.pump();
    expect(verified.single.nextStep, 'personalDetails');
  });

  testWidgets('a pasted message keeps only its digits', (tester) async {
    repository.verifyResults.add(
      const CodeVerified(nextStep: 'personalDetails', resumed: false),
    );
    await pumpScreen(tester);
    await tester.enterText(field(), 'Your code is 654 321');
    await tester.pump();
    expect(typed(tester), '654321');
    expect(repository.verifiedCodes, ['654321']);
  });

  testWidgets('a wrong code clears the boxes and explains', (tester) async {
    repository.verifyResults.add(
      const AppException(
        AppFailure.validation,
        statusCode: 400,
        code: 'invalid_or_expired_code',
      ),
    );
    await pumpScreen(tester);
    await tester.enterText(field(), '111111');
    await tester.pump();
    await tester.pump();
    expect(find.text('Wrong or expired code. Try again.'), findsOneWidget);
    expect(typed(tester), isEmpty);

    await tester.enterText(field(), '2');
    await tester.pump();
    expect(find.text('Wrong or expired code. Try again.'), findsNothing);
  });

  testWidgets('too many attempts and lost connections read kindly', (
    tester,
  ) async {
    repository.verifyResults.addAll([
      const AppException(
        AppFailure.rateLimited,
        statusCode: 429,
        retryAfter: Duration(seconds: 30),
      ),
    ]);
    await pumpScreen(tester);
    await tester.enterText(field(), '111111');
    await tester.pump();
    await tester.pump();
    expect(
      find.text('Too many attempts. Try again in a moment.'),
      findsOneWidget,
    );
    // Within Retry-After, tapping Verify does not call the server again.
    await tester.tap(verifyButton());
    await tester.pump();
    expect(repository.verifiedCodes, hasLength(1));

    repository.verifyResults.add(
      const AppException(AppFailure.networkUnavailable),
    );
    await tester.pump(const Duration(seconds: 31));
    await tester.tap(verifyButton());
    await tester.pump();
    await tester.pump();
    expect(
      find.text('Couldn\'t connect. Check your connection and try again.'),
      findsOneWidget,
    );
  });

  testWidgets('resend counts down, then sends a new code', (tester) async {
    repository.resendResults.add(delivery(resend: 59));
    await pumpScreen(tester, resend: 2);
    expect(find.text('Resend in 0:02'), findsOneWidget);
    await tester.tap(find.text('Resend in 0:02'));
    await tester.pump();
    expect(repository.resendKeys, isEmpty);

    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Resend code'), findsOneWidget);
    await tester.tap(find.text('Resend code'));
    await tester.pump();
    await tester.pump();
    expect(repository.resendKeys, hasLength(1));
    expect(find.text('We sent a new code.'), findsOneWidget);
    expect(find.text('Resend in 0:59'), findsOneWidget);
  });

  testWidgets('resend failures keep the person informed', (tester) async {
    repository.resendResults.addAll([
      const AppException(AppFailure.server, statusCode: 503),
      const AppException(
        AppFailure.rateLimited,
        statusCode: 429,
        retryAfter: Duration(seconds: 45),
      ),
    ]);
    await pumpScreen(tester, resend: 0);
    await tester.tap(find.text('Resend code'));
    await tester.pump();
    await tester.pump();
    expect(
      find.text("We couldn't send the code right now. Try again shortly."),
      findsOneWidget,
    );

    await tester.tap(find.text('Resend code'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Resend in 0:45'), findsOneWidget);
  });

  testWidgets('an expired sign-up goes back to the start', (tester) async {
    repository.resendResults.add(
      const AppException(
        AppFailure.validation,
        statusCode: 400,
        code: 'registration_expired',
      ),
    );
    await pumpScreen(tester, resend: 0);
    await tester.tap(find.text('Resend code'));
    await tester.pump();
    await tester.pump();
    expect(expiries, 1);
    expect(
      find.text('Your sign-up expired. Please start again.'),
      findsOneWidget,
    );
  });

  testWidgets('the code runs out after its lifetime', (tester) async {
    await pumpScreen(tester, expires: 3);
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('Code expired. Resend to get a new one.'), findsOneWidget);
    await tester.enterText(field(), '123456');
    await tester.pump();
    expect(repository.verifiedCodes, isEmpty);
  });

  testWidgets('an existing account is offered sign-in', (tester) async {
    repository.verifyResults.add(const AccountAlreadyExists());
    await pumpScreen(tester, channel: RegistrationChannel.email);
    expect(find.text('Change email'), findsOneWidget);
    expect(
      find.text('We sent a 6-digit code to a•••@b.com on email.'),
      findsOneWidget,
    );
    await tester.enterText(field(), '123456');
    await tester.pump();
    await tester.pump();
    expect(find.text('You already have an account'), findsOneWidget);
    expect(verifyButton(), findsNothing);
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    expect(signIns, ['a@b.com']);
  });

  testWidgets('back and Change number return to Get started', (tester) async {
    await pumpScreen(tester);
    await tester.tap(find.byTooltip('Back'));
    await tester.tap(find.text('Change number'));
    expect(changes, 2);
  });

  group('Paste code', () {
    late List<String?> clipboard;
    late int reads;

    setUp(() {
      clipboard = [];
      reads = 0;
    });

    void mockClipboard(WidgetTester tester) {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method != 'Clipboard.getData') return null;
          reads++;
          final text = clipboard.removeAt(0);
          return text == null ? null : {'text': text};
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
    }

    testWidgets('fills the boxes and submits a copied code', (tester) async {
      mockClipboard(tester);
      repository.verifyResults.add(
        const CodeVerified(nextStep: 'personalDetails', resumed: false),
      );
      await pumpScreen(tester);
      // The clipboard is never read just by opening the screen.
      expect(reads, 0);

      clipboard.add('654 321');
      await tester.tap(find.text('Paste code'));
      await tester.pump();
      await tester.pump();
      expect(reads, 1);
      expect(repository.verifiedCodes, ['654321']);
    });

    testWidgets('anything but a code says so and submits nothing', (
      tester,
    ) async {
      mockClipboard(tester);
      await pumpScreen(tester);
      clipboard.add('Your WeCan code is 654321');
      await tester.tap(find.text('Paste code'));
      await tester.pump();
      await tester.pump();
      expect(find.text('No code found to paste'), findsOneWidget);
      expect(repository.verifiedCodes, isEmpty);
    });

    test('only exactly six digits count', () {
      expect(PasteCodeButton.codeFrom('123456'), '123456');
      expect(PasteCodeButton.codeFrom(' 12 34 56\n'), '123456');
      expect(PasteCodeButton.codeFrom('12345'), isNull);
      expect(PasteCodeButton.codeFrom('1234567'), isNull);
      expect(PasteCodeButton.codeFrom('code 123456'), isNull);
      expect(PasteCodeButton.codeFrom(null), isNull);
    });
  });
}
