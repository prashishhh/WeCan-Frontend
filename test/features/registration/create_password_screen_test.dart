import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/config/app_config.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/links/external_link_opener.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_theme.dart';
import 'package:we_can/features/registration/domain/identity_provider.dart';
import 'package:we_can/features/registration/domain/password_rules.dart';
import 'package:we_can/features/registration/domain/registration_document.dart';
import 'package:we_can/features/registration/presentation/password/create_password_screen.dart';
import 'package:we_can/features/registration/presentation/password/widgets/account_terms.dart';
import 'package:we_can/features/registration/presentation/registration_providers.dart';
import 'package:we_can/features/registration/presentation/registration_step_outcome.dart';

import 'fake_registration_repository.dart';

final class _Opener implements ExternalLinkOpener {
  final opened = <Uri>[];

  @override
  Future<bool> open(Uri url) async {
    opened.add(url);
    return true;
  }

  @override
  Future<bool> openChecked(Uri url) => open(url);
}

final _terms = RegistrationDocument(
  id: 'terms-1',
  type: DocumentType.terms,
  version: '3',
  url: Uri.parse('https://we-can.test/terms'),
  requiredAction: ConsentAction.accept,
);
final _privacy = RegistrationDocument(
  id: 'privacy-1',
  type: DocumentType.privacy,
  version: '2',
  url: Uri.parse('https://we-can.test/privacy'),
  requiredAction: ConsentAction.acknowledge,
);
final _marketing = RegistrationDocument(
  id: 'marketing-1',
  type: DocumentType.marketing,
  version: '1',
  url: Uri.parse('https://we-can.test/marketing'),
);

void main() {
  late FakeRegistrationRepository repository;
  late _Opener opener;
  late List<RegistrationDetour> detours;
  late int created;
  SignUpOrigin? origin;

  setUp(() {
    repository = FakeRegistrationRepository();
    opener = _Opener();
    detours = [];
    created = 0;
  });

  Future<void> pump(WidgetTester tester, {bool withProvider = false}) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(AppConfig.fromValues()),
          registrationRepositoryProvider.overrideWithValue(repository),
          externalLinkOpenerProvider.overrideWithValue(opener),
          if (withProvider)
            signUpOriginProvider.overrideWithBuild(
              (_, _) => const SignUpOrigin(
                withProvider: true,
                provider: IdentityProvider.google,
              ),
            ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: CreatePasswordScreen(
            onBack: () {},
            onCreated: (value) {
              created++;
              origin = value;
            },
            onDetour: detours.add,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  bool enabled(WidgetTester tester) =>
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Create account'),
          )
          .onPressed !=
      null;

  Future<void> submit(WidgetTester tester) async {
    await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
    await tester.pump();
    await tester.pump();
    await tester.pump();
  }

  Map<String, ConsentAction> sent(int index) => {
    for (final d in repository.savedDecisions[index]) d.document.id: d.action,
  };

  testWidgets('15 characters create the account and accept the terms', (
    tester,
  ) async {
    repository
      ..documentResults.add([_terms, _privacy, _marketing])
      ..consentResults.add('complete')
      ..completeResults.add('ok');
    await pump(tester);
    expect(find.text('Create a password'), findsOneWidget);
    expect(find.bySemanticsLabel('Step 3 of 3'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'short');
    await tester.pump();
    expect(enabled(tester), isFalse);

    await tester.enterText(find.byType(TextField), 'river stone lamp');
    await tester.pump();
    expect(enabled(tester), isTrue);
    await submit(tester);
    expect(sent(0), {
      'terms-1': ConsentAction.accept,
      'privacy-1': ConsentAction.acknowledge,
      // Marketing starts off, so it is declined explicitly.
      'marketing-1': ConsentAction.decline,
    });
    expect(repository.passwords, ['river stone lamp']);
    expect(created, 1);
  });

  testWidgets('the marketing opt-in is sent when ticked', (tester) async {
    repository
      ..documentResults.add([_terms, _privacy, _marketing])
      ..consentResults.add('complete')
      ..completeResults.add('ok');
    await pump(tester);
    await tester.tap(find.text('Send me news and offers by email'));
    await tester.enterText(find.byType(TextField), 'river stone lamp');
    await tester.pump();
    await submit(tester);
    expect(sent(0)['marketing-1'], ConsentAction.accept);
  });

  testWidgets('after Apple or Google no password is asked or sent', (
    tester,
  ) async {
    repository
      ..documentResults.add([_terms, _privacy, _marketing])
      ..consentResults.add('complete')
      ..completeResults.add('ok');
    await pump(tester, withProvider: true);
    expect(find.text('Create your account'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.byType(AccountTerms), findsOneWidget);
    expect(enabled(tester), isTrue);
    await submit(tester);
    expect(sent(0)['terms-1'], ConsentAction.accept);
    expect(repository.passwords, [null]);
    expect(created, 1);
    // Signing in goes back to the provider the sign-up started with.
    expect(origin?.provider, IdentityProvider.google);
    expect(origin?.contact, isNull);
  });

  testWidgets('no opt-in is shown without a marketing document', (
    tester,
  ) async {
    repository.documentResults.add([_terms, _privacy]);
    await pump(tester);
    expect(find.text('Send me news and offers by email'), findsNothing);
  });

  testWidgets('the terms links open the exact documents', (tester) async {
    repository.documentResults.add([_terms, _privacy]);
    await pump(tester);
    final line = tester.widget<RichText>(
      find.descendant(
        of: find.byType(AccountTerms),
        matching: find.byType(RichText),
      ),
    );
    void tapLink(String text) {
      line.text.visitChildren((span) {
        if (span is TextSpan && span.text == text) {
          (span.recognizer! as TapGestureRecognizer).onTap!();
        }
        return true;
      });
    }

    tapLink('Terms of Service');
    tapLink('Privacy Policy');
    await tester.pump();
    expect(opener.opened, [_terms.url, _privacy.url]);
  });

  testWidgets('the line under the password rates its strength', (tester) async {
    repository.documentResults.add([_terms, _privacy]);
    await pump(tester);
    for (final (password, hint) in [
      ('short', 'At least 15 characters'),
      ('abcdefghijklmno', 'Good. A few more characters make it stronger.'),
      ('river stone lamp', 'Strong password'),
    ]) {
      await tester.enterText(find.byType(TextField), password);
      await tester.pump();
      expect(find.text(hint), findsOneWidget);
    }
  });

  testWidgets('a held sign-up says where the review stands', (tester) async {
    AppException held(String status) => AppException(
      AppFailure.unexpected,
      statusCode: 409,
      code: 'review_required',
      reviewStatus: status,
    );
    repository
      ..documentResults.add([_terms, _privacy])
      ..consentResults.addAll(['complete', 'complete', 'complete'])
      ..completeResults.addAll([
        held('none'),
        held('waiting'),
        held('refused'),
      ]);
    await pump(tester);
    await tester.enterText(find.byType(TextField), 'river stone lamp');
    await tester.pump();
    await submit(tester);
    await submit(tester);
    await submit(tester);
    expect(detours, [
      RegistrationDetour.reviewRequired,
      RegistrationDetour.reviewWaiting,
      RegistrationDetour.reviewRefused,
    ]);
  });

  testWidgets('the password is hidden until shown', (tester) async {
    repository.documentResults.add([_terms, _privacy]);
    await pump(tester);
    expect(
      tester.widget<TextField>(find.byType(TextField)).obscureText,
      isTrue,
    );
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(
      tester.widget<TextField>(find.byType(TextField)).obscureText,
      isFalse,
    );
  });

  testWidgets('new terms are loaded and accepted on the next tap', (
    tester,
  ) async {
    final newTerms = RegistrationDocument(
      id: 'terms-2',
      type: DocumentType.terms,
      version: '4',
      url: _terms.url,
      requiredAction: ConsentAction.accept,
    );
    repository
      ..documentResults.addAll([
        [_terms, _privacy],
        [newTerms, _privacy],
      ])
      ..consentResults.addAll([
        const AppException(
          AppFailure.unexpected,
          statusCode: 409,
          code: 'consent_outdated',
        ),
        'complete',
      ])
      ..completeResults.add('ok');
    await pump(tester);
    await tester.enterText(find.byType(TextField), 'river stone lamp');
    await tester.pump();
    await submit(tester);
    expect(
      find.text(
        'Our Terms or Privacy Policy just changed. '
        'Tap Create account again to accept the new version.',
      ),
      findsOneWidget,
    );
    expect(created, 0);
    await submit(tester);
    expect(sent(1).keys, contains('terms-2'));
    expect(created, 1);
  });

  testWidgets('server answers are explained or redirect', (tester) async {
    repository
      ..documentResults.add([_terms, _privacy])
      ..consentResults.addAll(['complete', 'complete', 'complete'])
      ..completeResults.addAll([
        const AppException(
          AppFailure.validation,
          statusCode: 400,
          code: 'password_blocked',
        ),
        const AppException(
          AppFailure.unexpected,
          statusCode: 409,
          code: 'username_unavailable',
        ),
        const AppException(
          AppFailure.unexpected,
          statusCode: 409,
          code: 'identity_conflict',
        ),
      ]);
    await pump(tester);
    await tester.enterText(find.byType(TextField), 'password123456789');
    await tester.pump();

    await submit(tester);
    expect(
      find.text('This password is too common. Try a longer phrase.'),
      findsOneWidget,
    );
    await submit(tester);
    await submit(tester);
    expect(detours, [
      RegistrationDetour.username,
      RegistrationDetour.accountExists,
    ]);
  });

  testWidgets('an expired token sends sign-up back to the start', (
    tester,
  ) async {
    repository.documentResults.add(
      const AppException(AppFailure.unauthorized, statusCode: 401),
    );
    await pump(tester);
    expect(detours, [RegistrationDetour.sessionExpired]);
  });

  test('length matches the server', () {
    expect(PasswordRules.hasValidLength('a' * 14), isFalse);
    expect(PasswordRules.hasValidLength('a' * 15), isTrue);
    expect(PasswordRules.hasValidLength('a' * 129), isFalse);
  });
}
