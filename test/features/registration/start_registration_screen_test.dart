import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_theme.dart';
import 'package:we_can/features/registration/domain/identity_provider.dart';
import 'package:we_can/features/registration/domain/registration_channel.dart';
import 'package:we_can/features/registration/presentation/start/start_registration_screen.dart';

/// Lets transitions finish. The wordmark's eyes keep moving on this screen,
/// so the test cannot wait for every animation to stop.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  late List<(String, RegistrationChannel)> created;
  late List<String> signIns;
  late List<IdentityProvider> providers;

  Future<void> pumpScreen(
    WidgetTester tester, {
    Size size = const Size(393, 852),
    ThemeData? theme,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: theme ?? AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: StartRegistrationScreen(
            onCreateAccount: (destination, channel) =>
                created.add((destination, channel)),
            onSignIn: signIns.add,
            onProvider: providers.add,
          ),
        ),
      ),
    );
    await _settle(tester);
  }

  Finder createButton() => find.widgetWithText(FilledButton, 'Create account');
  bool createEnabled(WidgetTester tester) =>
      tester.widget<FilledButton>(createButton()).onPressed != null;

  setUp(() {
    created = [];
    signIns = [];
    providers = [];
  });

  testWidgets('starts in phone mode with Nepal and a disabled button', (
    tester,
  ) async {
    await pumpScreen(tester);
    expect(find.text('Mobile number'), findsOneWidget);
    expect(find.text('+977'), findsOneWidget);
    expect(
      find.text("We'll send a code to this number on WhatsApp."),
      findsOneWidget,
    );
    expect(createEnabled(tester), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a valid mobile number creates an account by WhatsApp', (
    tester,
  ) async {
    await pumpScreen(tester);
    await tester.enterText(find.byType(TextField), '9841234567');
    await tester.pump();
    expect(createEnabled(tester), isTrue);
    await tester.tap(createButton());
    expect(created, [('+9779841234567', RegistrationChannel.whatsApp)]);
  });

  testWidgets('an invalid number shows its error only after leaving', (
    tester,
  ) async {
    await pumpScreen(tester);
    await tester.enterText(find.byType(TextField), '98412');
    await tester.pump();
    expect(find.textContaining('valid mobile number'), findsNothing);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(find.text('Enter a valid mobile number for Nepal.'), findsOneWidget);
    expect(createEnabled(tester), isFalse);
    expect(created, isEmpty);
  });

  testWidgets('email mode validates and keeps each mode\'s text', (
    tester,
  ) async {
    await pumpScreen(tester);
    await tester.enterText(find.byType(TextField), '9841234567');
    await tester.tap(find.text('Use email instead'));
    await _settle(tester);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text("We'll send a code to this email."), findsOneWidget);
    expect(find.text('+977'), findsNothing);
    expect(createEnabled(tester), isFalse);

    await tester.enterText(find.byType(TextField), ' sita@mail.com ');
    await tester.pump();
    await tester.tap(createButton());
    expect(created, [('sita@mail.com', RegistrationChannel.email)]);

    await tester.tap(find.text('Use mobile number instead'));
    await _settle(tester);
    expect(find.text('9841234567'), findsOneWidget);
  });

  testWidgets('sign in passes what was typed, even when empty', (tester) async {
    await pumpScreen(tester);
    await tester.tap(find.text('Already have an account? Sign in'));
    await tester.enterText(find.byType(TextField), '9841234567');
    await tester.tap(find.text('Already have an account? Sign in'));
    expect(signIns, ['', '+9779841234567']);
    expect(created, isEmpty);
  });

  testWidgets('the consent line with both legal links is shown', (
    tester,
  ) async {
    await pumpScreen(tester);
    expect(
      find.textContaining('By continuing, you agree to our'),
      findsOneWidget,
    );
    expect(find.textContaining('Privacy Policy'), findsOneWidget);
    expect(find.textContaining('Terms of Service'), findsOneWidget);
  });

  testWidgets('Apple and Google report their provider', (tester) async {
    await pumpScreen(tester);
    await tester.tap(find.text('Continue with Apple'));
    await tester.tap(find.text('Continue with Google'));
    expect(providers, [IdentityProvider.apple, IdentityProvider.google]);
  });

  testWidgets('the country picker searches and changes the code', (
    tester,
  ) async {
    await pumpScreen(tester);
    await tester.tap(find.text('+977'));
    await _settle(tester);
    expect(find.text('Country or region'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'india');
    await _settle(tester);
    await tester.tap(find.text('India'));
    await _settle(tester);
    expect(find.text('+91'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '9812345678');
    await tester.pump();
    await tester.tap(createButton());
    expect(created.single.$1, '+919812345678');
  });

  for (final size in const [Size(320, 568), Size(393, 852), Size(430, 932)]) {
    testWidgets('fits a ${size.width.toInt()}-wide phone', (tester) async {
      await pumpScreen(tester, size: size);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('works in dark mode with theme colours', (tester) async {
    await pumpScreen(tester, theme: AppTheme.dark);
    expect(tester.takeException(), isNull);
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(
      scaffold.backgroundColor,
      AppTheme.dark.colorScheme.surfaceContainer,
    );
  });

  testWidgets('the country box always matches the field height', (
    tester,
  ) async {
    await pumpScreen(tester);
    double boxHeight() =>
        tester.getSize(find.bySemanticsLabel(RegExp('^Country:'))).height;
    double fieldHeight() => tester.getSize(find.byType(TextField)).height;
    expect(boxHeight(), fieldHeight());

    await tester.enterText(find.byType(TextField), '98412');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(find.text('Enter a valid mobile number for Nepal.'), findsOneWidget);
    expect(boxHeight(), fieldHeight());
  });
}
