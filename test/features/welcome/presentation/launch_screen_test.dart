import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/config/app_config.dart';
import 'package:we_can/core/links/external_link_opener.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/brand/brand_intro.dart';
import 'package:we_can/design_system/theme/app_theme.dart';
import 'package:we_can/features/welcome/domain/welcome_repository.dart';
import 'package:we_can/features/welcome/presentation/launch/launch_screen.dart';
import 'package:we_can/features/welcome/presentation/welcome_providers.dart';

/// Keeps the flag in memory and can be told to fail.
final class _FakeWelcomeRepository implements WelcomeRepository {
  _FakeWelcomeRepository({this.failing = false});

  var seen = false;
  final bool failing;
  var marks = 0;

  /// When set, saving waits until it completes, like slow storage.
  Completer<void>? gate;

  @override
  Future<bool> hasSeenGetStarted() async {
    if (failing) throw Exception('storage unavailable');
    return seen;
  }

  @override
  Future<void> markGetStartedSeen() async {
    marks++;
    await gate?.future;
    if (failing) throw Exception('storage unavailable');
    seen = true;
  }
}

/// Records the pages it was asked to open.
final class _FakeLinkOpener implements ExternalLinkOpener {
  _FakeLinkOpener({this.succeeds = true});

  final bool succeeds;
  final opened = <Uri>[];

  @override
  Future<bool> open(Uri url) async {
    opened.add(url);
    return succeeds;
  }
}

final _config = AppConfig.fromValues();

void main() {
  late _FakeWelcomeRepository repository;
  late _FakeLinkOpener links;
  late int done;

  Future<void> pumpLaunch(
    WidgetTester tester, {
    Size size = const Size(393, 852),
    bool reduceMotion = false,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(_config),
          welcomeRepositoryProvider.overrideWithValue(repository),
          externalLinkOpenerProvider.overrideWithValue(links),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(disableAnimations: reduceMotion),
            child: child!,
          ),
          home: LaunchScreen(onDone: () => done++),
        ),
      ),
    );
  }

  setUp(() {
    repository = _FakeWelcomeRepository();
    links = _FakeLinkOpener();
    done = 0;
  });

  testWidgets('a new device sees the intro, then Get Started', (tester) async {
    await pumpLaunch(tester);
    await tester.pump();
    // Get Started is underneath but cannot be tapped during the intro.
    expect(find.text('Continue').hitTestable(), findsNothing);
    await tester.pump(BrandIntro.duration);
    await tester.pumpAndSettle();
    expect(find.text('Continue'), findsOneWidget);
    expect(find.bySemanticsLabel('WE CAN'), findsOneWidget);
    expect(done, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Continue remembers completion and moves on once', (
    tester,
  ) async {
    repository.gate = Completer<void>();
    await pumpLaunch(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pump();
    await tester.tap(find.text('Continue'), warnIfMissed: false);
    expect(done, 0);
    repository.gate!.complete();
    await tester.pumpAndSettle();
    expect(repository.seen, isTrue);
    expect(repository.marks, 1);
    expect(done, 1);
  });

  testWidgets('a returning device skips Get Started after the intro', (
    tester,
  ) async {
    repository.seen = true;
    await pumpLaunch(tester);
    await tester.pumpAndSettle();
    expect(find.text('Continue'), findsNothing);
    expect(done, 1);
  });

  testWidgets('storage failures still let the person continue', (tester) async {
    repository = _FakeWelcomeRepository(failing: true);
    await pumpLaunch(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(done, 1);
  });

  testWidgets('reduce motion shows Get Started without the animation', (
    tester,
  ) async {
    await pumpLaunch(tester, reduceMotion: true);
    await tester.pump();
    await tester.pump();
    expect(find.text('Continue'), findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('legal links open the configured pages', (tester) async {
    await pumpLaunch(tester);
    await tester.pumpAndSettle();
    await tester.tapOnText(find.textRange.ofSubstring('Privacy Policy'));
    await tester.tapOnText(find.textRange.ofSubstring('Terms of Service'));
    await tester.pump();
    expect(links.opened, [_config.privacyPolicyUrl, _config.termsOfServiceUrl]);
    expect(done, 0);
  });

  testWidgets('a link that fails to open explains itself', (tester) async {
    links = _FakeLinkOpener(succeeds: false);
    await pumpLaunch(tester);
    await tester.pumpAndSettle();
    await tester.tapOnText(find.textRange.ofSubstring('Privacy Policy'));
    await tester.pump();
    expect(
      find.text("Couldn't open the page. Please try again."),
      findsOneWidget,
    );
  });

  for (final size in const [Size(320, 568), Size(393, 852), Size(412, 915)]) {
    testWidgets('Get Started fits a ${size.width.toInt()}-wide phone', (
      tester,
    ) async {
      await pumpLaunch(tester, size: size);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final button = tester.getRect(find.text('Continue'));
      expect(button.bottom, lessThanOrEqualTo(size.height));
    });
  }
}
