import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/app/router/route_names.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/preview/style_guide_screen.dart';
import 'package:we_can/design_system/tokens/app_motion.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/layout/we_can_scaffold.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/now_people.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/item/item_page.dart';
import 'package:we_can/features/discovery/presentation/lists/item_list_page.dart';
import 'package:we_can/features/discovery/presentation/notifications/notifications_page.dart';
import 'package:we_can/features/discovery/presentation/now/free_now_page.dart';
import 'package:we_can/features/discovery/presentation/now/free_person_page.dart';
import 'package:we_can/features/discovery/presentation/now/invitation_page.dart';
import 'package:we_can/features/discovery/presentation/now/invitations_page.dart';
import 'package:we_can/features/discovery/presentation/now/now_page.dart';
import 'package:we_can/features/discovery/presentation/saved/saved_page.dart';
import 'package:we_can/features/discovery/presentation/search/search_list_page.dart';
import 'package:we_can/features/discovery/presentation/search/search_page.dart';
import 'package:we_can/features/discovery/presentation/shell/home_shell.dart';
import 'package:we_can/features/login/presentation/login_providers.dart';
import 'package:we_can/features/login/presentation/reset/new_password_screen.dart';
import 'package:we_can/features/login/presentation/reset/reset_code_screen.dart';
import 'package:we_can/features/login/presentation/reset/reset_start_screen.dart';
import 'package:we_can/features/login/presentation/sign_in/sign_in_args.dart';
import 'package:we_can/features/login/presentation/sign_in/sign_in_screen.dart';
import 'package:we_can/features/login/presentation/signed_in/signed_in_screen.dart';
import 'package:we_can/features/registration/domain/identity_provider.dart';
import 'package:we_can/features/registration/domain/provider_handoff.dart';
import 'package:we_can/features/registration/domain/sign_up_review.dart';
import 'package:we_can/features/registration/presentation/about/about_you_screen.dart';
import 'package:we_can/features/registration/presentation/handoff/provider_handoff_screen.dart';
import 'package:we_can/features/registration/presentation/password/create_password_screen.dart';
import 'package:we_can/features/registration/presentation/registration_step_outcome.dart';
import 'package:we_can/features/registration/presentation/review/sign_up_review_screen.dart';
import 'package:we_can/features/registration/presentation/start/start_registration_page.dart';
import 'package:we_can/features/registration/presentation/username/choose_username_screen.dart';
import 'package:we_can/features/registration/presentation/verify/verify_code_args.dart';
import 'package:we_can/features/registration/presentation/verify/verify_code_screen.dart';
import 'package:we_can/features/welcome/presentation/launch/launch_screen.dart';

/// Supplies the app's router and disposes of it with the app.
final appRouterProvider = Provider<GoRouter>((ref) {
  final router = createAppRouter(
    hasSession: () => ref.read(loginRepositoryProvider).hasSession(),
  );
  ref.onDispose(router.dispose);
  return router;
});

/// Builds the router. The app opens on the launch flow, which hands over
/// to home when [hasSession] finds a stored sign-in, and otherwise to the
/// screen that starts registration or sign-in.
GoRouter createAppRouter({
  String initialLocation = RoutePaths.launch,
  Future<bool> Function()? hasSession,
}) {
  Future<void> leaveLaunch(BuildContext context) async {
    var signedIn = false;
    try {
      signedIn = await hasSession?.call() ?? false;
    } on Object {
      // Unreadable storage counts as signed out; signing in fixes it.
    }
    if (!context.mounted) return;
    context.goNamed(signedIn ? RouteNames.home : RouteNames.startRegistration);
  }

  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: RoutePaths.launch,
        name: RouteNames.launch,
        // No transition: the launch flow fades into the next screen itself.
        pageBuilder: (context, state) => NoTransitionPage(
          child: LaunchScreen(onDone: () => leaveLaunch(context)),
        ),
      ),
      GoRoute(
        path: RoutePaths.startRegistration,
        name: RouteNames.startRegistration,
        builder: (context, state) => StartRegistrationPage(
          onCodeSent: (args) =>
              context.pushNamed(RouteNames.verifyCode, extra: args),
          onSignIn: (loginHint) => _signIn(context, loginHint: loginHint),
          // New and returning people take the same way; the reply says
          // which one this is.
          onProvider: (provider) => _signIn(context, provider: provider),
        ),
      ),
      GoRoute(
        path: RoutePaths.verifyCode,
        name: RouteNames.verifyCode,
        // The code details travel in memory only. Opened without them, for
        // example by a reload in the browser, the sign-up starts again.
        redirect: (context, state) =>
            state.extra is VerifyCodeArgs ? null : RoutePaths.startRegistration,
        builder: (context, state) {
          void backToStart() => context.canPop()
              ? context.pop()
              : context.goNamed(RouteNames.startRegistration);
          return VerifyCodeScreen(
            args: state.extra! as VerifyCodeArgs,
            onVerified: (result) =>
                _openStep(context, result.nextStep, replace: true),
            onSignIn: (loginHint) => _signIn(context, loginHint: loginHint),
            onForgotPassword: (loginHint) =>
                context.pushNamed(RouteNames.resetPassword, extra: loginHint),
            onChangeDestination: backToStart,
            onRegistrationExpired: backToStart,
          );
        },
      ),
      GoRoute(
        path: RoutePaths.aboutYou,
        name: RouteNames.aboutYou,
        builder: (context, state) {
          final strings = AppLocalizations.of(context);
          return AboutYouScreen(
            // The code is used up, so back starts over at Get started.
            onBack: () => context.goNamed(RouteNames.startRegistration),
            onSaved: (nextStep) => _openStep(context, nextStep),
            onSessionExpired: () =>
                _detour(context, RegistrationDetour.sessionExpired),
            onIneligible: () => _restart(context, strings.signUpClosedAge),
          );
        },
      ),
      GoRoute(
        path: RoutePaths.chooseUsername,
        name: RouteNames.chooseUsername,
        builder: (context, state) => ChooseUsernameScreen(
          onBack: () => _back(context, RouteNames.aboutYou),
          onSaved: (nextStep) => _openStep(context, nextStep),
          onStepRequired: () =>
              _detour(context, RegistrationDetour.personalDetails),
          onSessionExpired: () =>
              _detour(context, RegistrationDetour.sessionExpired),
        ),
      ),
      GoRoute(
        path: RoutePaths.createPassword,
        name: RouteNames.createPassword,
        builder: (context, state) => CreatePasswordScreen(
          onBack: () => _back(context, RouteNames.chooseUsername),
          onCreated: (origin) => _signIn(
            context,
            loginHint: origin.contact,
            provider: origin.provider,
            firstTime: true,
          ),
          onDetour: (detour) => _detour(context, detour),
        ),
      ),
      GoRoute(
        path: RoutePaths.signUpReview,
        name: RouteNames.signUpReview,
        // The status comes from the server's last answer only.
        redirect: (context, state) => state.extra is SignUpReviewStatus
            ? null
            : RoutePaths.startRegistration,
        builder: (context, state) => SignUpReviewScreen(
          status: state.extra! as SignUpReviewStatus,
          onBack: () => _back(context, RouteNames.createPassword),
          onDone: () => context.goNamed(RouteNames.startRegistration),
          onNotNeeded: () => _back(context, RouteNames.createPassword),
          onSessionExpired: () =>
              _detour(context, RegistrationDetour.sessionExpired),
        ),
      ),
      GoRoute(
        path: RoutePaths.signIn,
        name: RouteNames.signIn,
        // See-through and without a transition, so the screen that opened
        // sign-in stays under the browser sheet until the welcome fades in.
        pageBuilder: (context, state) {
          final args = state.extra is SignInArgs
              ? state.extra! as SignInArgs
              : const SignInArgs();
          return CustomTransitionPage(
            opaque: false,
            transitionDuration: Duration.zero,
            reverseTransitionDuration: Duration.zero,
            transitionsBuilder: (_, _, _, child) => child,
            child: SignInScreen(
              args: args,
              // A finished sign-up cannot be returned to, so closing the page
              // after it starts over at Get started.
              onCancelled: () => args.firstTime
                  ? context.goNamed(RouteNames.startRegistration)
                  : _back(context, RouteNames.startRegistration),
              onSignedIn: () => context.goNamed(RouteNames.home),
              onForgotPassword: (loginHint) => context.pushReplacementNamed(
                RouteNames.resetPassword,
                extra: loginHint,
              ),
              onSignUpNeeded: (handoff) => context.pushReplacementNamed(
                RouteNames.providerHandoff,
                extra: handoff,
              ),
            ),
          );
        },
      ),
      GoRoute(
        path: RoutePaths.providerHandoff,
        name: RouteNames.providerHandoff,
        // The hand-off lives in memory only and works once.
        redirect: (context, state) => state.extra is ProviderHandoff
            ? null
            : RoutePaths.startRegistration,
        builder: (context, state) => ProviderHandoffScreen(
          handoff: state.extra! as ProviderHandoff,
          onContinue: (nextStep) => _openStep(context, nextStep, replace: true),
          onBack: () => context.goNamed(RouteNames.startRegistration),
        ),
      ),
      GoRoute(
        path: RoutePaths.resetPassword,
        name: RouteNames.resetPassword,
        builder: (context, state) => ResetStartScreen(
          loginHint: state.extra is String ? state.extra! as String : null,
          onBack: () => _back(context, RouteNames.startRegistration),
          onCodeSent: () =>
              context.pushNamed(RouteNames.resetCode, extra: _resetFlow),
        ),
      ),
      GoRoute(
        path: RoutePaths.resetCode,
        name: RouteNames.resetCode,
        // The reset lives in memory only; opened on its own, for example by
        // a reload in the browser, it starts again.
        redirect: (context, state) =>
            state.extra == _resetFlow ? null : RoutePaths.resetPassword,
        builder: (context, state) => ResetCodeScreen(
          onBack: () => _back(context, RouteNames.resetPassword),
          onVerified: () => context.pushReplacementNamed(
            RouteNames.resetNewPassword,
            extra: _resetFlow,
          ),
        ),
      ),
      GoRoute(
        path: RoutePaths.resetNewPassword,
        name: RouteNames.resetNewPassword,
        redirect: (context, state) =>
            state.extra == _resetFlow ? null : RoutePaths.resetPassword,
        builder: (context, state) => NewPasswordScreen(
          onBack: () => _back(context, RouteNames.resetPassword),
          onResetExpired: () => _back(context, RouteNames.resetPassword),
          // Every session has ended, so signing in starts from Get started.
          onPasswordChanged: (loginHint) {
            final router = GoRouter.of(context)
              ..goNamed(RouteNames.startRegistration);
            final hint = loginHint?.trim();
            router.pushNamed(
              RouteNames.signIn,
              extra: SignInArgs(
                loginHint: hint == null || hint.isEmpty ? null : hint,
              ),
            );
          },
        ),
      ),
      GoRoute(
        path: RoutePaths.home,
        name: RouteNames.home,
        // Fades in, so the welcome dissolves into home instead of sliding.
        pageBuilder: (context, state) => CustomTransitionPage(
          transitionDuration: AppMotion.slow,
          transitionsBuilder: (_, animation, _, child) =>
              FadeTransition(opacity: animation, child: child),
          child: Consumer(
            builder: (context, ref, _) =>
                ref.watch(discoveryRepositoryProvider) == null
                ? _signedInScreen(context)
                : HomeShell(
                    onOpen: (destination) =>
                        _openFromHome(context, destination),
                    onSessionEnded: () => _endSession(context),
                  ),
          ),
        ),
      ),
      GoRoute(
        path: RoutePaths.profile,
        name: RouteNames.profile,
        builder: (context, state) => _signedInScreen(
          context,
          onBack: () => _back(context, RouteNames.home),
        ),
      ),
      GoRoute(
        path: RoutePaths.item,
        name: RouteNames.item,
        redirect: (context, state) =>
            _itemRef(state) == null ? RoutePaths.home : null,
        // Comes up over the page it was opened from, which stays as it was.
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          fullscreenDialog: true,
          child: ItemPage(
            itemRef: _itemRef(state)!,
            preview: state.extra is DiscoveryItem
                ? state.extra! as DiscoveryItem
                : null,
            onClose: () => _back(context, RouteNames.home),
            onFinishProfile: () =>
                _openFromHome(context, const FinishProfileDestination()),
            onSessionEnded: () => _endSession(context),
          ),
        ),
      ),
      GoRoute(
        path: RoutePaths.list,
        name: RouteNames.list,
        redirect: (context, state) =>
            _section(state) == null ? RoutePaths.home : null,
        builder: (context, state) => ItemListPage(
          section: _section(state)!,
          onOpen: (destination) => _openFromHome(context, destination),
          onBack: () => _back(context, RouteNames.home),
          onSessionEnded: () => _endSession(context),
        ),
      ),
      GoRoute(
        path: RoutePaths.saved,
        name: RouteNames.saved,
        builder: (context, state) => SavedPage(
          onOpen: (destination) => _openFromHome(context, destination),
          onBack: () => _back(context, RouteNames.home),
          onSessionEnded: () => _endSession(context),
        ),
      ),
      GoRoute(
        path: RoutePaths.notifications,
        name: RouteNames.notifications,
        builder: (context, state) => NotificationsPage(
          onOpen: (destination) => _openFromHome(context, destination),
          onBack: () => _back(context, RouteNames.home),
          onSessionEnded: () => _endSession(context),
        ),
      ),
      GoRoute(
        path: RoutePaths.search,
        name: RouteNames.search,
        builder: (context, state) => SearchPage(
          onOpen: (destination) => _openFromHome(context, destination),
          onBack: () => _back(context, RouteNames.home),
          onSessionEnded: () => _endSession(context),
        ),
      ),
      GoRoute(
        path: RoutePaths.searchList,
        name: RouteNames.searchList,
        // What was typed travels in memory only, never in the address.
        redirect: (context, state) =>
            state.extra is SearchListDestination ? null : RoutePaths.search,
        builder: (context, state) => SearchListPage(
          search: state.extra! as SearchListDestination,
          onOpen: (destination) => _openFromHome(context, destination),
          onBack: () => _back(context, RouteNames.search),
          onSessionEnded: () => _endSession(context),
        ),
      ),
      ..._nowRoutes,
      if (kDebugMode)
        GoRoute(
          path: RoutePaths.styleGuide,
          name: RouteNames.styleGuide,
          builder: (context, state) => const StyleGuideScreen(),
        ),
    ],
    errorBuilder: (context, state) {
      final strings = AppLocalizations.of(context);
      return WeCanScaffold(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              strings.notFoundTitle,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: AppSpacing.medium),
            Text(strings.notFoundMessage),
            const SizedBox(height: AppSpacing.large),
            WeCanButton(
              label: strings.returnHome,
              onPressed: () => context.goNamed(RouteNames.startRegistration),
            ),
          ],
        ),
      );
    },
  );
}

/// The plain account screen: home until the home page is connected to the
/// backend, and the profile behind the home page.
Widget _signedInScreen(BuildContext context, {VoidCallback? onBack}) =>
    SignedInScreen(
      onBack: onBack,
      onSignedOut: () => context.goNamed(RouteNames.startRegistration),
      onSessionEnded: () => _endSession(context),
    );

void _endSession(BuildContext context) =>
    _restart(context, AppLocalizations.of(context).sessionEnded);

/// Opens what was tapped on the home page. Each new screen gets its case
/// here; until then a short message says that it is not there yet.
void _openFromHome(BuildContext context, HomeDestination destination) {
  switch (destination) {
    case ProfileDestination():
      context.pushNamed(RouteNames.profile);
    case ItemDestination(:final item):
      _openItem(context, ItemRef.of(item), preview: item);
    case PlanDestination(:final plan):
      _openItem(
        context,
        ItemRef(switch (plan.type) {
          PlanType.activity => ItemType.activity,
          PlanType.event => ItemType.event,
        }, plan.id),
      );
    case OwnEntryDestination(:final entry):
      _openItem(context, entry.ref);
    case RefDestination(:final ref):
      _openItem(context, ref);
    case SavedDestination():
      context.pushNamed(RouteNames.saved);
    case NotificationsDestination():
      context.pushNamed(RouteNames.notifications);
    case SearchDestination():
      context.pushNamed(RouteNames.search);
    case SearchListDestination():
      context.pushNamed(RouteNames.searchList, extra: destination);
    case SectionDestination(:final section) when section != HomeSection.people:
      context.pushNamed(
        RouteNames.list,
        pathParameters: {'section': section.name},
      );
    case NowDestination():
      context.pushNamed(RouteNames.now);
    case InvitationsDestination():
      context.pushNamed(RouteNames.nowInvitations);
    case FinishProfileDestination() ||
        MatchChatDestination() ||
        ChatDestination() ||
        NoticeDestination() ||
        SectionDestination() ||
        PlansDestination():
      _showMessage(context, AppLocalizations.of(context).comingSoonBody);
  }
}

void _finishProfile(BuildContext context) =>
    _openFromHome(context, const FinishProfileDestination());

void _openMatchChat(BuildContext context) =>
    _openFromHome(context, const MatchChatDestination());

/// WE CAN NOW. The page of one person comes from its list, because the
/// backend has no answer for a single session or invitation. An address
/// without that person leads to the list.
final _nowRoutes = [
  GoRoute(
    path: RoutePaths.now,
    name: RouteNames.now,
    pageBuilder: (context, state) => MaterialPage(
      key: state.pageKey,
      fullscreenDialog: true,
      child: NowPage(
        onClose: () => _back(context, RouteNames.home),
        onSeeOthers: () => context.pushNamed(RouteNames.freeNow),
        onOpenInvitations: () => context.pushNamed(RouteNames.nowInvitations),
        onOpenChat: () => _openMatchChat(context),
        onFinishProfile: () => _finishProfile(context),
        onSessionEnded: () => _endSession(context),
      ),
    ),
  ),
  GoRoute(
    path: RoutePaths.freeNow,
    name: RouteNames.freeNow,
    builder: (context, state) => FreeNowPage(
      onOpen: (person) => context.pushNamed(
        RouteNames.freePerson,
        pathParameters: {'id': person.sessionId},
        extra: person,
      ),
      onBack: () => _back(context, RouteNames.home),
      onFinishProfile: () => _finishProfile(context),
      onSessionEnded: () => _endSession(context),
    ),
  ),
  GoRoute(
    path: RoutePaths.freePerson,
    name: RouteNames.freePerson,
    redirect: (context, state) =>
        state.extra is FreePerson ? null : RoutePaths.freeNow,
    pageBuilder: (context, state) => MaterialPage(
      key: state.pageKey,
      fullscreenDialog: true,
      child: FreePersonPage(
        person: state.extra! as FreePerson,
        onClose: () => _back(context, RouteNames.freeNow),
        onFinishProfile: () => _finishProfile(context),
        onSessionEnded: () => _endSession(context),
      ),
    ),
  ),
  GoRoute(
    path: RoutePaths.nowInvitations,
    name: RouteNames.nowInvitations,
    builder: (context, state) => InvitationsPage(
      onOpen: (invitation) => context.pushNamed(
        RouteNames.nowInvitation,
        pathParameters: {'id': invitation.id},
        extra: invitation,
      ),
      onBack: () => _back(context, RouteNames.home),
      onFinishProfile: () => _finishProfile(context),
      onSessionEnded: () => _endSession(context),
    ),
  ),
  GoRoute(
    path: RoutePaths.nowInvitation,
    name: RouteNames.nowInvitation,
    redirect: (context, state) =>
        state.extra is NowInvitation ? null : RoutePaths.nowInvitations,
    pageBuilder: (context, state) => MaterialPage(
      key: state.pageKey,
      fullscreenDialog: true,
      child: InvitationPage(
        invitation: state.extra! as NowInvitation,
        onClose: () => _back(context, RouteNames.nowInvitations),
        onOpenChat: () => _openMatchChat(context),
        onFinishProfile: () => _finishProfile(context),
        onSessionEnded: () => _endSession(context),
      ),
    ),
  ),
];

/// Opens the page of one thing. [preview] is the card that was tapped; the
/// page shows it until the rest has loaded.
void _openItem(BuildContext context, ItemRef item, {DiscoveryItem? preview}) =>
    context.pushNamed(
      RouteNames.item,
      pathParameters: {'type': item.type.name, 'id': item.id},
      extra: preview,
    );

/// Which list the address names, or null for an unknown one. People have a
/// page of their own, with more than a list.
HomeSection? _section(GoRouterState state) {
  final section = HomeSection.values
      .asNameMap()[state.pathParameters['section']];
  return section == HomeSection.people ? null : section;
}

/// Which thing the address names, or null for an unknown kind.
ItemRef? _itemRef(GoRouterState state) {
  final type = ItemType.values.asNameMap()[state.pathParameters['type']];
  final id = state.pathParameters['id'];
  return type == null || id == null ? null : ItemRef(type, id);
}

/// Shows a short message at the bottom of the app, above any route change.
void _showMessage(BuildContext context, String message) {
  ScaffoldMessenger.maybeOf(context)
      ?.showSnackBar(SnackBar(content: Text(message)));
}

/// Opens the sign-up step the server named. Forward steps are pushed so
/// back returns to the step before; [replace] starts a fresh stack, as
/// after verification.
void _openStep(BuildContext context, String nextStep, {bool replace = false}) {
  final route = switch (nextStep) {
    'personalDetails' => RouteNames.aboutYou,
    'username' => RouteNames.chooseUsername,
    // The agreements are recorded on the password step.
    'consents' || 'complete' => RouteNames.createPassword,
    _ => null,
  };
  if (route == null) {
    _showMessage(context, AppLocalizations.of(context).verifiedNextSoon);
  } else if (replace) {
    context.goNamed(route);
  } else {
    context.pushNamed(route);
  }
}

/// Marks a reset step opened from the step before it.
const _resetFlow = 'passwordReset';

/// Opens the sign-in page over the current screen.
void _signIn(
  BuildContext context, {
  String? loginHint,
  IdentityProvider? provider,
  bool firstTime = false,
}) {
  final hint = loginHint?.trim();
  context.pushNamed(
    RouteNames.signIn,
    extra: SignInArgs(
      loginHint: hint == null || hint.isEmpty ? null : hint,
      provider: provider,
      firstTime: firstTime,
    ),
  );
}

/// Returns to the previous step, or opens [fallback] when there is none,
/// for example after a reload in the browser.
void _back(BuildContext context, String fallback) =>
    context.canPop() ? context.pop() : context.goNamed(fallback);

/// Sends sign-up where a step said it must go.
void _detour(BuildContext context, RegistrationDetour detour) {
  final strings = AppLocalizations.of(context);
  switch (detour) {
    case RegistrationDetour.sessionExpired:
      _restart(context, strings.sessionExpired);
    case RegistrationDetour.personalDetails:
      _showMessage(context, strings.personalDetailsNeeded);
      context.goNamed(RouteNames.aboutYou);
    case RegistrationDetour.username:
      _showMessage(context, strings.usernameTakenAgain);
      context.goNamed(RouteNames.chooseUsername);
    case RegistrationDetour.accountExists:
      _restart(context, strings.accountExistsSignIn);
    case RegistrationDetour.reviewRequired:
      _review(context, SignUpReviewStatus.notRequested);
    case RegistrationDetour.reviewWaiting:
      _review(context, SignUpReviewStatus.waiting);
    case RegistrationDetour.reviewRefused:
      _review(context, SignUpReviewStatus.refused);
  }
}

/// Opens the review over Create password, so back returns to it.
void _review(BuildContext context, SignUpReviewStatus status) =>
    context.pushNamed(RouteNames.signUpReview, extra: status);

/// Shows [message] and goes back to Get started.
void _restart(BuildContext context, String message) {
  _showMessage(context, message);
  context.goNamed(RouteNames.startRegistration);
}
