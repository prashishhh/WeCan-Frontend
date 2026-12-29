import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/app/app.dart';
import 'package:we_can/app/router/app_router.dart';
import 'package:we_can/app/router/route_names.dart';
import 'package:we_can/app/settings_summary_source.dart';
import 'package:we_can/core/config/app_config.dart';
import 'package:we_can/core/photos/photo_picker.dart';
import 'package:we_can/core/time/clock.dart';
import 'package:we_can/features/discovery/data/demo_alert_repository.dart';
import 'package:we_can/features/discovery/data/demo_block_list_repository.dart';
import 'package:we_can/features/discovery/data/demo_chat_repository.dart';
import 'package:we_can/features/discovery/data/demo_community_repository.dart';
import 'package:we_can/features/discovery/data/demo_connection_repository.dart';
import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/data/demo_item_repository.dart';
import 'package:we_can/features/discovery/data/demo_list_repository.dart';
import 'package:we_can/features/discovery/data/demo_notice_repository.dart';
import 'package:we_can/features/discovery/data/demo_notification_repository.dart';
import 'package:we_can/features/discovery/data/demo_now_repository.dart';
import 'package:we_can/features/discovery/data/demo_people_repository.dart';
import 'package:we_can/features/discovery/data/demo_plan_host.dart';
import 'package:we_can/features/discovery/data/demo_plan_maker.dart';
import 'package:we_can/features/discovery/data/demo_plan_repository.dart';
import 'package:we_can/features/discovery/data/demo_profile_repository.dart';
import 'package:we_can/features/discovery/data/demo_saved_repository.dart';
import 'package:we_can/features/discovery/data/demo_search_repository.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/login/data/demo_account_access.dart';
import 'package:we_can/features/login/data/demo_login_repository.dart';
import 'package:we_can/features/login/data/demo_password_reset_repository.dart';
import 'package:we_can/features/login/presentation/login_providers.dart';
import 'package:we_can/features/registration/data/demo_registration_repository.dart';
import 'package:we_can/features/registration/presentation/registration_providers.dart';
import 'package:we_can/features/settings/presentation/settings_providers.dart';
import 'package:we_can/features/users/data/demo_account_leaving_repository.dart';
import 'package:we_can/features/users/data/demo_account_names_repository.dart';
import 'package:we_can/features/users/presentation/users_providers.dart';

import '../features/discovery/fake_people_repository.dart';
import '../features/discovery/fake_plan_maker.dart';

final class _Picker implements PhotoPicker {
  const _Picker();

  @override
  Future<String?> pick() async => 'assets/demo/cafe.jpg';
}

/// Runs the whole journey through the real router and screens, with the
/// demo repositories standing in for the backend: sign up, get welcomed,
/// sign out, and sign in again.
void main() {
  late DemoLoginRepository login;
  late FakePlanFormStore planForms;

  Future<void> wait(WidgetTester tester, [int steps = 12]) async {
    // The wordmark's eyes never stop moving, so settle in fixed steps.
    for (var i = 0; i < steps; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> start(
    WidgetTester tester, {
    bool withHome = false,
    bool isNewcomer = false,
    DateTime Function()? clock,
  }) async {
    final time = clock ?? () => DateTime(2026, 6);
    final discovery = DemoDiscoveryRepository(
      clock: time,
      isNewcomer: isNewcomer,
    );
    final items = DemoItemRepository(discovery);
    final communities = DemoCommunityRepository(discovery);
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    login = DemoLoginRepository(clock: time);
    final access = DemoAccountAccess(
      clock: time,
      isRecentlySignedIn: () => login.isRecentlySignedIn,
      delay: Duration.zero,
    );
    planForms = FakePlanFormStore();
    final router = createAppRouter(
      initialLocation: RoutePaths.startRegistration,
      hasSession: login.hasSession,
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appRouterProvider.overrideWithValue(router),
          appConfigProvider.overrideWithValue(AppConfig.fromValues()),
          clockProvider.overrideWithValue(time),
          registrationRepositoryProvider.overrideWithValue(
            DemoRegistrationRepository(
              termsUrl: Uri.parse('https://we-can.test/terms'),
              privacyUrl: Uri.parse('https://we-can.test/privacy'),
            ),
          ),
          loginRepositoryProvider.overrideWithValue(login),
          if (withHome) ...[
            discoveryRepositoryProvider.overrideWithValue(discovery),
            itemRepositoryProvider.overrideWithValue(items),
            safetyRepositoryProvider.overrideWithValue(items),
            listRepositoryProvider.overrideWithValue(
              DemoListRepository(discovery),
            ),
            peopleRepositoryProvider.overrideWithValue(
              DemoPeopleRepository(discovery),
            ),
            connectionRepositoryProvider.overrideWithValue(
              DemoConnectionRepository(discovery),
            ),
            sessionRepositoryProvider.overrideWithValue(access),
            signInMethodsRepositoryProvider.overrideWithValue(access),
            settingsSummaryProvider.overrideWith(summarizeSettings),
            alertRepositoryProvider.overrideWithValue(
              DemoAlertRepository(discovery),
            ),
            blockListRepositoryProvider.overrideWithValue(
              DemoBlockListRepository(discovery),
            ),
            noticeRepositoryProvider.overrideWithValue(
              DemoNoticeRepository(discovery),
            ),
            accountLeavingRepositoryProvider.overrideWithValue(
              DemoAccountLeavingRepository(
                clock: time,
                isRecentlySignedIn: () => login.isRecentlySignedIn,
              ),
            ),
            peopleViewStoreProvider.overrideWithValue(FakePeopleViewStore()),
            communityPostsProvider.overrideWithValue(communities),
            communityPeopleProvider.overrideWithValue(communities),
            communityMakerProvider.overrideWithValue(communities),
            planMakerProvider.overrideWithValue(DemoPlanMaker(discovery)),
            planHostProvider.overrideWithValue(DemoPlanHost(discovery)),
            planFormStoreProvider.overrideWithValue(planForms),
            planRepositoryProvider.overrideWithValue(
              DemoPlanRepository(discovery),
            ),
            nowRepositoryProvider.overrideWithValue(
              DemoNowRepository(discovery),
            ),
            chatRepositoryProvider.overrideWithValue(
              DemoChatRepository(discovery),
            ),
            savedRepositoryProvider.overrideWithValue(
              DemoSavedRepository(discovery),
            ),
            notificationRepositoryProvider.overrideWithValue(
              DemoNotificationRepository(discovery),
            ),
            profileRepositoryProvider.overrideWithValue(
              DemoProfileRepository(discovery),
            ),
            photoPickerProvider.overrideWithValue(const _Picker()),
            accountNamesRepositoryProvider.overrideWithValue(
              DemoAccountNamesRepository(clock: time),
            ),
            ownNamesProvider.overrideWith(
              (ref) => ref.watch(accountNamesProvider.future),
            ),
            searchRepositoryProvider.overrideWithValue(
              DemoSearchRepository(discovery),
            ),
          ],
          passwordResetRepositoryProvider.overrideWithValue(
            DemoPasswordResetRepository(),
          ),
        ],
        child: const WeCanApp(),
      ),
    );
    await wait(tester);
  }

  /// Opens the settings from the menu of the profile.
  Future<void> openSettings(WidgetTester tester) async {
    await tester.tap(find.bySemanticsLabel('More about your profile').last);
    await wait(tester);
    await tester.tap(find.text('Settings'));
    await wait(tester);
  }

  /// Signs out from the settings behind the profile.
  Future<void> signOut(WidgetTester tester) async {
    await openSettings(tester);
    await tester.tap(find.text('Leave'));
    await wait(tester);
    await tester.tap(find.text('Sign out'));
    await wait(tester);
    await tester.tap(find.text('Sign out').last);
    await wait(tester);
  }

  Future<void> tapButton(WidgetTester tester, String label) async {
    await tester.tap(find.widgetWithText(FilledButton, label));
    await wait(tester, 15);
  }

  testWidgets('a new person signs up, is welcomed and reaches home', (
    tester,
  ) async {
    await start(tester);

    // Get started.
    await tester.enterText(find.byType(TextField), '9841234567');
    await tester.pump();
    await tapButton(tester, 'Create account');

    // Verify code.
    expect(find.text('Enter the code'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '123456');
    await wait(tester, 15);

    // Step 1: About you.
    expect(find.bySemanticsLabel('Step 1 of 3'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(0), 'Alex Morgan');
    await tester.enterText(find.byType(TextField).at(1), 'Alex');
    await tester.tap(find.text('Select your birth date'));
    await wait(tester);
    await tapButton(tester, 'Continue');

    // Step 2: Pick a username.
    expect(find.bySemanticsLabel('Step 2 of 3'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'alex.morgan');
    await wait(tester, 15);
    await tapButton(tester, 'Continue');

    // Step 3: Create password, which also accepts the agreements.
    expect(find.bySemanticsLabel('Step 3 of 3'), findsOneWidget);
    expect(find.textContaining('By creating an account'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'river stone lamp');
    await tester.pump();
    await tapButton(tester, 'Create account');
    // Saving the agreements, creating the account and signing in.
    await wait(tester, 15);

    // Signed in: welcome, then home.
    expect(find.text('Welcome to'), findsOneWidget);
    expect(await login.hasSession(), isTrue);
    await wait(tester, 30);
    expect(find.text('Hi, Alex'), findsOneWidget);

    // Sign out returns to Get started.
    await tester.tap(find.text('Sign out'));
    await wait(tester);
    expect(find.text('Get started with'), findsOneWidget);
    expect(await login.hasSession(), isFalse);
  });

  testWidgets('signing in opens the home page, whose profile signs out', (
    tester,
  ) async {
    await start(tester, withHome: true);
    unawaited(login.signIn());
    await wait(tester);
    final router = GoRouter.of(tester.element(find.byType(TextField).first));
    router.goNamed(RouteNames.home);
    await wait(tester, 20);
    expect(find.text('Bharatpur'), findsOneWidget);

    // A card opens its page over the home page, which stays as it was.
    await tester.tap(find.text('Asha'));
    await wait(tester, 20);
    expect(find.text('Connect'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Close'));
    await wait(tester);
    expect(find.text('Connect'), findsNothing);

    // An address that names no known kind of thing leads home.
    unawaited(router.push('/items/planet/1'));
    await wait(tester, 20);
    expect(find.text('Bharatpur'), findsWidgets);
    router.goNamed(RouteNames.home);
    await wait(tester, 20);

    await tester.tap(find.bySemanticsLabel('Your profile'));
    await wait(tester);
    await tester.tap(find.bySemanticsLabel('Close'));
    await wait(tester);
    expect(find.text('Bharatpur'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Your profile'));
    await wait(tester);
    await signOut(tester);
    expect(find.text('Get started with'), findsOneWidget);
  });

  testWidgets('the settings change what they say, down to leaving', (
    tester,
  ) async {
    var now = DateTime(2026, 6);
    await start(tester, withHome: true, clock: () => now);
    unawaited(login.signIn());
    await wait(tester);
    final router = GoRouter.of(tester.element(find.byType(TextField).first))
      ..goNamed(RouteNames.home);
    await wait(tester, 20);
    unawaited(router.push('/profile'));
    await wait(tester, 20);
    await openSettings(tester);

    Future<void> tap(Finder what) async {
      await tester.ensureVisible(what);
      await wait(tester, 3);
      await tester.tap(what);
      await wait(tester, 20);
    }

    Future<void> back() => tap(find.bySemanticsLabel('Back').last);

    expect(find.text('People can find you'), findsOneWidget);
    await tap(find.text('Alerts'));
    await tap(find.text('Quiet hours'));
    await tap(find.byType(Switch));
    await back();
    expect(find.text('10 PM to 7 AM'), findsOneWidget);
    await back();
    expect(find.text('On, silent from 10 PM'), findsOneWidget);

    await tap(find.text('Privacy'));
    await tap(find.text('Blocked people'));
    await tap(find.text('Unblock').first);
    await tap(find.text('Unblock').last);
    expect(find.text('Rohan'), findsNothing);
    await back();
    expect(find.text('Sarita'), findsOneWidget);
    await back();

    // The only other way in is asked for again after ten minutes.
    now = now.add(const Duration(hours: 1));
    await tap(find.text('Sign-in'));
    await tap(find.text('Remove'));
    await tap(find.text('Remove Google'));
    expect(find.text('Is it you?'), findsOneWidget);
    await tap(find.text('Sign in'));
    expect(find.text('Google'), findsNothing);
    await tap(find.text('Your devices'));
    expect(find.text('This iPhone'), findsOneWidget);
    await back();
    await back();

    await tap(find.text('Help'));
    await tap(find.text('How to report'));
    expect(find.text('Our team reads it'), findsOneWidget);
    await back();
    await back();

    await tap(find.text('Leave'));
    await tap(find.text('Delete account'));
    await tap(find.text('Delete my account'));
    await tap(find.text('Delete my account').last);
    expect(find.bySemanticsLabel('Goodbye, Aayush'), findsOneWidget);
    expect(await login.hasSession(), isFalse);
    await tap(find.text('Done'));
    expect(find.text('Get started with'), findsOneWidget);
  });

  testWidgets('news from the team opens its page', (tester) async {
    await start(tester, withHome: true);
    unawaited(login.signIn());
    await wait(tester);
    final router = GoRouter.of(tester.element(find.byType(TextField).first))
      ..goNamed(RouteNames.home);
    await wait(tester, 20);
    unawaited(router.push('/notices/${DemoNoticeRepository.removal}'));
    await wait(tester, 20);
    expect(find.bySemanticsLabel('We removed your post'), findsOneWidget);
    // Nobody lands on a goodbye by its address alone.
    router.go('/farewell');
    await wait(tester, 20);
    expect(find.text('Get started with'), findsOneWidget);
  });

  testWidgets('someone says they are free, meets who asks, and ends it', (
    tester,
  ) async {
    await start(tester, withHome: true);
    unawaited(login.signIn());
    await wait(tester);
    final router = GoRouter.of(tester.element(find.byType(TextField).first))
      ..goNamed(RouteNames.home);
    await wait(tester, 20);

    Future<void> tap(Finder what) async {
      await tester.ensureVisible(what);
      await wait(tester, 3);
      await tester.tap(what);
      await wait(tester, 20);
    }

    await tap(find.text("I'm free"));
    await tap(find.text('Next'));
    await tap(find.text('Next'));
    await tap(find.text("I'm free now"));
    expect(find.text('Bharatpur, now'), findsOneWidget);
    await tap(find.text('2 requests'));
    await tap(find.bySemanticsLabel('Accept, Kiran'));
    expect(find.text('Accepted'), findsOneWidget);

    // Whoever is met writes first, answers, and may already want to connect.
    await tap(find.text('Open chat'));
    expect(find.textContaining('Nice that it works out'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'At the river?');
    await tester.pump();
    await tap(find.text('Send'));
    await wait(tester, 30);
    expect(find.text('Sounds good to me.'), findsOneWidget);
    await tap(find.text('Answer'));
    await tap(find.text('Accept').last);
    expect(find.textContaining('You can write until'), findsNothing);
    await tap(find.bySemanticsLabel('Back').last);
    await tap(find.bySemanticsLabel('Back').last);
    expect(find.text('Meeting Kiran'), findsOneWidget);
    await tap(find.bySemanticsLabel('Back').last);
    expect(find.text("You're meeting Kiran"), findsOneWidget);

    // The ring on the home page leads to the session.
    await tap(find.bySemanticsLabel("See who's free now"));
    await tap(find.text('End'));
    await tap(find.text('End').last);
    await tap(find.text('Yes'));
    expect(find.text('Free right now?'), findsWidgets);

    // Every page opens by its address alone.
    unawaited(router.push('/now/people/riya'));
    await wait(tester, 20);
    expect(find.text('Cold brew and a long chat?'), findsWidgets);
    unawaited(router.push('/chats/nobody'));
    await wait(tester, 20);
    expect(find.text('Not available'), findsOneWidget);
    unawaited(router.push('/now/invitations/nobody'));
    await wait(tester, 20);
    expect(find.text('This is no longer available'), findsOneWidget);
  });

  testWidgets('someone looks through a whole list and joins from it', (
    tester,
  ) async {
    await start(tester, withHome: true);
    unawaited(login.signIn());
    await wait(tester);
    GoRouter.of(tester.element(find.byType(TextField).first))
        .goNamed(RouteNames.home);
    await wait(tester, 20);

    Future<void> tap(Finder what) async {
      await tester.ensureVisible(what);
      await wait(tester, 3);
      await tester.tap(what);
      await wait(tester, 20);
    }

    await tap(find.text('Activities').first);
    expect(find.text('Sketching in the park'), findsOneWidget);
    await tap(find.text('Sketching in the park'));
    expect(find.text('Bring a pencil. No talent needed.'), findsOneWidget);
    await tap(find.bySemanticsLabel('Close').last);
    await tap(find.bySemanticsLabel('Back').last);

    // Communities are a tab; joining one moves it to the person's own.
    await tester.tap(find.text('Communities').last);
    await wait(tester, 20);
    await tap(find.text('Trail Walkers').last);
    await tap(find.text('Ask to join'));
    expect(find.text('Before you join'), findsOneWidget);
    await tap(find.text('Ask to join').last);
    expect(
      find.text('You asked to join. An admin will answer.'),
      findsOneWidget,
    );
    await tap(find.bySemanticsLabel('Back').last);
    expect(find.text('86 members'), findsNothing);

    // People have a page of their own, so this address leads home.
    final router = GoRouter.of(tester.element(find.text('Home Bakers').last));
    unawaited(router.push('/lists/people'));
    await wait(tester, 20);
    expect(find.text('Free right now?'), findsOneWidget);
  });

  testWidgets('someone accepts an invitation and writes in its chat', (
    tester,
  ) async {
    await start(tester, withHome: true);
    unawaited(login.signIn());
    await wait(tester);
    GoRouter.of(tester.element(find.byType(TextField).first))
        .goNamed(RouteNames.home);
    await wait(tester, 20);

    Future<void> tap(Finder what) async {
      await tester.ensureVisible(what);
      await wait(tester, 3);
      await tester.tap(what);
      await wait(tester, 20);
    }

    await tap(find.text('Plans').last);
    expect(find.text('Nima invites you'), findsOneWidget);
    await tap(find.text('Accept'));
    expect(find.text('Nima invites you'), findsNothing);
    await tester.drag(
      find.byType(CustomScrollView).last,
      const Offset(0, -400),
    );
    await wait(tester, 10);
    await tap(
      find.bySemanticsLabel('Open the chat of Evening by the water').last,
    );
    expect(find.text('Evening by the water'), findsOneWidget);
    expect(find.text('Nima'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'I bring the snacks');
    await wait(tester, 3);
    await tap(find.text('Send'));
    expect(find.text('I bring the snacks'), findsOneWidget);
    // The sample host answers after two seconds.
    await wait(tester, 30);
  });

  testWidgets('someone makes a plan, and leaves another half-finished', (
    tester,
  ) async {
    await start(tester, withHome: true);
    unawaited(login.signIn());
    await wait(tester);
    final router = GoRouter.of(tester.element(find.byType(TextField).first))
      ..goNamed(RouteNames.home);
    await wait(tester, 20);

    Future<void> tap(Finder what) async {
      await tester.ensureVisible(what);
      await wait(tester, 3);
      await tester.tap(what);
      await wait(tester, 20);
    }

    await tap(find.text('Plans').last);
    await tap(find.text('Make a plan'));
    await tap(find.text('Small activity'));
    await tester.enterText(find.byType(TextField).first, 'Chess in the park');
    await tester.enterText(find.byType(TextField).last, 'Bring a board.');
    // The page scrolls to the field first.
    await wait(tester, 10);
    await tap(find.text('Board games'));
    await tap(find.text('Next'));
    await tap(find.text('Next'));
    await tap(find.text('Decide the place later'));
    await tap(find.text('See how it looks'));
    await tap(find.text('Publish'));
    await tap(find.text('See your plan'));
    expect(find.text('Chess in the park'), findsOneWidget);
    expect(find.text('Bring a board.'), findsOneWidget);
    await tap(find.bySemanticsLabel('Close').last);
    expect(find.textContaining('Chess in the park'), findsOneWidget);

    await tap(find.text('Make a plan'));
    await tap(find.text('Event'));
    await tester.enterText(find.byType(TextField).first, 'Lantern walk');
    await tap(find.bySemanticsLabel('Close').last);
    expect(planForms.kept?.title, 'Lantern walk');

    // A draft shows in the list, and is changed and deleted from its page.
    await tap(find.text('Make a plan'));
    await tap(find.textContaining('Lantern walk'));
    await tester.enterText(find.byType(TextField).last, 'Bring a light.');
    await wait(tester, 10);
    await tap(find.text('Music'));
    await tap(find.text('Next'));
    await tap(find.text('Next'));
    await tester.enterText(find.byType(TextField).first, 'City Park');
    await wait(tester, 10);
    await tap(find.text('Next'));
    await tap(find.text('See how it looks'));
    await tap(find.text('Save as draft'));
    expect(planForms.kept, isNull);
    await tap(find.text('Lantern walk'));
    await tap(find.text('Edit'));
    await tester.enterText(find.byType(TextField).first, 'Candle walk');
    await wait(tester, 10);
    await tap(find.text('Next'));
    await tap(find.text('Next'));
    await tap(find.text('Next'));
    await tap(find.text('See how it looks'));
    await tap(find.text('Save as draft'));
    expect(find.text('Candle walk'), findsOneWidget);
    // The message about the saved draft lies over the button for a while.
    await wait(tester, 40);
    await tap(find.text('Delete draft'));
    await tap(find.text('Delete draft').last);
    expect(find.text('Candle walk'), findsNothing);
    await wait(tester, 40);
    await tester.drag(
      find.byType(CustomScrollView).last,
      const Offset(0, 2000),
    );
    await wait(tester, 20);

    await tap(find.text('Make a plan'));
    await tap(find.text('Event'));
    await tester.enterText(find.byType(TextField).first, 'Lantern walk');
    await tap(find.bySemanticsLabel('Close').last);
    // Whoever signs in next must not find it.
    unawaited(router.push('/profile'));
    await wait(tester, 20);
    await signOut(tester);
    expect(planForms.kept, isNull);
  });

  testWidgets('somebody new finishes their profile and shows it', (
    tester,
  ) async {
    var now = DateTime(2026, 6);
    await start(tester, withHome: true, isNewcomer: true, clock: () => now);
    unawaited(login.signIn());
    await wait(tester);
    GoRouter.of(tester.element(find.byType(TextField).first))
        .goNamed(RouteNames.home);
    await wait(tester, 20);

    Future<void> tap(Finder what) async {
      await tester.ensureVisible(what);
      await wait(tester, 3);
      await tester.tap(what);
      await wait(tester, 20);
    }

    await tap(find.text('Finish your profile'));
    expect(find.text('1 of 5'), findsOneWidget);
    await tap(find.text('Friendship'));
    // Stopping half-way keeps the answer.
    await tap(find.text('Later'));
    expect(find.textContaining('4 short steps left'), findsOneWidget);
    await tap(find.text('Finish your profile'));
    expect(find.text('2 of 5'), findsOneWidget);
    await tap(find.text('Trekking'));
    await tap(find.text('Next'));
    await tester.enterText(find.byType(TextField), 'Pokhara');
    await wait(tester, 10);
    await tap(find.textContaining('Pokhara').last);
    await tap(find.text('Next'));
    await tester.enterText(
      find.byType(TextField),
      'I like long walks and strong tea.',
    );
    await wait(tester, 5);
    await tap(find.text('Next'));
    await tap(find.text('Choose a photo'));
    await tap(find.text('Use this photo'));
    await wait(tester, 20);
    expect(find.bySemanticsLabel('That is everything'), findsOneWidget);
    await tap(find.text('Look around'));
    expect(find.text('We are checking your photo'), findsOneWidget);

    now = now.add(const Duration(minutes: 1));
    await tester.tap(find.text('We are checking your photo'));
    await wait(tester, 20);
    await tap(find.text('Show my profile'));
    await tap(find.text('Agree and show my profile'));
    expect(
      find.text('Others can see you. This is how you look to them.'),
      findsOneWidget,
    );
    expect(find.text('Aayush'), findsOneWidget);

    // The names have pages of their own, and the profile takes them over.
    // The message about being visible lies over the button for a while.
    await wait(tester, 40);
    await tap(find.text('Edit profile'));
    await tap(find.text('Name and username'));
    await tap(find.text('Change').first);
    await tester.enterText(find.byType(TextField), 'Aayush C');
    await wait(tester, 5);
    await tap(find.text('Save'));
    expect(find.textContaining('You can change it again on'), findsOneWidget);
    await tap(find.bySemanticsLabel('Back').last);
    expect(find.text('Aayush C, @aayush.c'), findsOneWidget);
  });

  testWidgets('someone searches, saves what they find and reads the news', (
    tester,
  ) async {
    await start(tester, withHome: true);
    unawaited(login.signIn());
    await wait(tester);
    final router = GoRouter.of(tester.element(find.byType(TextField).first))
      ..goNamed(RouteNames.home);
    await wait(tester, 20);

    Future<void> tap(Finder what) async {
      await tester.tap(what);
      await wait(tester, 20);
    }

    await tap(find.bySemanticsLabel('Search plans, places and communities'));
    await tester.enterText(find.byType(TextField), 'trail');
    await wait(tester, 20);
    await tap(find.text('Trail Walkers'));
    await tap(find.bySemanticsLabel('More about Trail Walkers'));
    await tap(find.text('Save'));
    await tap(find.bySemanticsLabel('Back').last);
    // What was typed is never part of an address.
    expect(router.state.uri.toString(), '/search');
    await tap(find.bySemanticsLabel('Back').last);

    // The last saved comes first.
    await tap(find.bySemanticsLabel('Saved items'));
    expect(
      tester.getTopLeft(find.text('Trail Walkers').last).dy,
      lessThan(tester.getTopLeft(find.text('City Park').last).dy),
    );
    await tap(find.bySemanticsLabel('Back').last);

    // Reading one takes it off the bell.
    await tap(find.bySemanticsLabel('Notifications, 4 unread'));
    await tap(find.bySemanticsLabel(RegExp('Bikash sent you a message')));
    expect(find.textContaining('This chat is closed.'), findsOneWidget);
    await tap(find.text('Connect'));
    expect(find.text('Requested'), findsOneWidget);
    await tap(find.bySemanticsLabel('Back').last);
    await tap(find.bySemanticsLabel(RegExp('Kiran wants to connect')));
    expect(find.text('Connect'), findsNothing);
    await tap(find.bySemanticsLabel('Close').last);
    await tap(find.bySemanticsLabel('Back').last);
    expect(find.bySemanticsLabel('Notifications, 2 unread'), findsOneWidget);

    // An address without its search leads to the search page.
    unawaited(router.push('/search/list'));
    await wait(tester, 20);
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('an unfinished sign-up continues where it stopped, and a held '
      'one reaches the team', (tester) async {
    Future<void> verify() async {
      await tapButton(tester, 'Create account');
      await tester.enterText(find.byType(TextField), '123456');
      await wait(tester, 20);
    }

    await start(tester);
    await tester.enterText(find.byType(TextField), '9841234567');
    await tester.pump();
    await verify();
    await tester.enterText(find.byType(TextField).at(0), 'Alex Morgan');
    await tester.enterText(find.byType(TextField).at(1), 'Alex');
    await tester.tap(find.text('Select your birth date'));
    await wait(tester);
    await tapButton(tester, 'Continue');
    expect(find.bySemanticsLabel('Step 2 of 3'), findsOneWidget);

    // Leaves, then verifies the same number again.
    await tester.tap(find.byTooltip('Back'));
    await wait(tester);
    await tester.tap(find.byTooltip('Back'));
    await wait(tester);
    await tester.enterText(find.byType(TextField), '9841234567');
    await tester.pump();
    await verify();
    expect(find.bySemanticsLabel('Step 2 of 3'), findsOneWidget);

    // Back shows what was saved.
    await tester.tap(find.byTooltip('Back'));
    await wait(tester);
    expect(find.text('Alex Morgan'), findsOneWidget);
    await tapButton(tester, 'Continue');

    // This demo name makes the team look at the sign-up first.
    await tester.enterText(find.byType(TextField), 'review');
    await wait(tester, 15);
    await tapButton(tester, 'Continue');
    await tester.enterText(find.byType(TextField), 'river stone lamp');
    await tester.pump();
    await tapButton(tester, 'Create account');
    await wait(tester, 15);
    expect(find.text('One more check'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'This number is new.');
    await tester.pump();
    await tapButton(tester, 'Send to our team');
    await tapButton(tester, 'Done');
    expect(find.text('Get started with'), findsOneWidget);
  });

  testWidgets('a returning person is welcomed back', (tester) async {
    await start(tester);
    await tester.tap(find.text('Already have an account? Sign in'));
    await wait(tester, 10);
    expect(find.text('Welcome back'), findsOneWidget);
    await wait(tester, 30);
    expect(find.text('Hi, Alex'), findsOneWidget);
  });

  testWidgets('a person who forgot their password resets it and signs in', (
    tester,
  ) async {
    await start(tester);
    await tester.enterText(find.byType(TextField), '9841234567');
    await tester.pump();
    await tapButton(tester, 'Create account');

    // The demo code 000000 means the number already has an account.
    await tester.enterText(find.byType(TextField), '000000');
    await wait(tester, 15);
    await tester.tap(find.widgetWithText(TextButton, 'Forgot password?'));
    await wait(tester);

    // Step 1: the number is already filled in.
    expect(find.text('Reset your password'), findsOneWidget);
    expect(find.text('+9779841234567'), findsOneWidget);
    await tapButton(tester, 'Send code');

    // Step 2.
    expect(find.textContaining('If an account exists'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '123456');
    await wait(tester, 15);

    // Step 3.
    expect(find.text('Choose a new password'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'river stone lamp');
    await tester.pump();
    await tapButton(tester, 'Change password');
    expect(find.text('Password changed'), findsOneWidget);

    // Then signing in opens by itself.
    await wait(tester, 45);
    expect(find.text('Welcome back'), findsOneWidget);
    await wait(tester, 30);
    expect(find.text('Hi, Alex'), findsOneWidget);
  });

  testWidgets('a new person from Google signs up without a password', (
    tester,
  ) async {
    await start(tester);
    await tester.ensureVisible(find.text('Continue with Google'));
    await tester.tap(find.text('Continue with Google'));
    await wait(tester, 25);

    expect(find.bySemanticsLabel('Step 1 of 3'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(0), 'Alex Morgan');
    await tester.enterText(find.byType(TextField).at(1), 'Alex');
    await tester.tap(find.text('Select your birth date'));
    await wait(tester);
    await tapButton(tester, 'Continue');
    await tester.enterText(find.byType(TextField), 'alex.morgan');
    await wait(tester, 15);
    await tapButton(tester, 'Continue');

    expect(find.text('Create your account'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    await tapButton(tester, 'Create account');
    await wait(tester, 15);
    expect(find.text('Welcome to'), findsOneWidget);
    await wait(tester, 30);
    expect(find.text('Hi, Alex'), findsOneWidget);
  });

  testWidgets('a host answers, invites, and cancels an event with a reason', (
    tester,
  ) async {
    await start(tester, withHome: true);
    unawaited(login.signIn());
    await wait(tester);
    final router = GoRouter.of(tester.element(find.byType(TextField).first))
      ..goNamed(RouteNames.home);
    await wait(tester, 20);

    Future<void> tap(Finder what) async {
      await tester.ensureVisible(what);
      await wait(tester, 3);
      await tester.tap(what);
      await wait(tester, 20);
    }

    await tap(find.text('Plans').last);
    await tap(find.text('See requests').first);
    await tap(find.text('Accept').first);
    await tap(find.text('Invited'));
    await tap(find.text('Invite').last);
    await tap(find.text('Invite').first);
    expect(find.text('Invited'), findsWidgets);
    await tap(find.bySemanticsLabel('Back').last);
    await tap(find.bySemanticsLabel('Back').last);

    // Every page of a plan opens by its address alone.
    unawaited(router.push('/plans/event/river-music/registered'));
    await wait(tester, 20);
    expect(find.text('42 registered'), findsOneWidget);
    await tap(find.bySemanticsLabel('Back').last);

    unawaited(router.push('/items/event/river-music'));
    await wait(tester, 20);
    await tap(find.bySemanticsLabel('More about this plan'));
    await tap(find.text('Cancel this event'));
    await tap(find.text('Cancel this event').last);
    await tester.enterText(find.byType(TextField).last, 'The river is high.');
    await wait(tester, 5);
    await tap(find.textContaining('Send to'));
    expect(find.text('Cancelled'), findsOneWidget);
    expect(find.bySemanticsLabel('Save'), findsNothing);

    // An activity has no registrations, so this address leads home.
    unawaited(router.push('/plans/activity/games/registered'));
    await wait(tester, 20);
    expect(find.text('Free right now?'), findsOneWidget);
  });
}
