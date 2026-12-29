import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/app/router/route_names.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/preview/style_guide_screen.dart';
import 'package:we_can/design_system/tokens/app_motion.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/layout/we_can_scaffold.dart';
import 'package:we_can/features/discovery/domain/community_people.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/now_people.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/plan_form.dart';
import 'package:we_can/features/discovery/domain/plan_people.dart';
import 'package:we_can/features/discovery/presentation/alerts/alerts_page.dart';
import 'package:we_can/features/discovery/presentation/alerts/quiet_hours_page.dart';
import 'package:we_can/features/discovery/presentation/chat/chat_page.dart';
import 'package:we_can/features/discovery/presentation/community/about_page.dart';
import 'package:we_can/features/discovery/presentation/community/community_page.dart';
import 'package:we_can/features/discovery/presentation/community_people/community_invite_page.dart';
import 'package:we_can/features/discovery/presentation/community_people/community_people_page.dart';
import 'package:we_can/features/discovery/presentation/community_plans/community_plans_page.dart';
import 'package:we_can/features/discovery/presentation/community_posts/post_page.dart';
import 'package:we_can/features/discovery/presentation/community_posts/write_post_page.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/event_host/cover_page.dart';
import 'package:we_can/features/discovery/presentation/event_host/guests_page.dart';
import 'package:we_can/features/discovery/presentation/event_host/updates_page.dart';
import 'package:we_can/features/discovery/presentation/event_host/write_update_page.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/item/item_page.dart';
import 'package:we_can/features/discovery/presentation/lists/item_list_page.dart';
import 'package:we_can/features/discovery/presentation/make_community/community_answer_page.dart';
import 'package:we_can/features/discovery/presentation/make_community/community_cover_page.dart';
import 'package:we_can/features/discovery/presentation/make_community/edit_community_page.dart';
import 'package:we_can/features/discovery/presentation/make_community/make_community_page.dart';
import 'package:we_can/features/discovery/presentation/make_plan/make_plan_page.dart';
import 'package:we_can/features/discovery/presentation/notices/notice_page.dart';
import 'package:we_can/features/discovery/presentation/notifications/notifications_page.dart';
import 'package:we_can/features/discovery/presentation/now/free_person_page.dart';
import 'package:we_can/features/discovery/presentation/now/now_page.dart';
import 'package:we_can/features/discovery/presentation/now/now_start_page.dart';
import 'package:we_can/features/discovery/presentation/now/request_page.dart';
import 'package:we_can/features/discovery/presentation/now/requests_page.dart';
import 'package:we_can/features/discovery/presentation/people/cards/connected_page.dart';
import 'package:we_can/features/discovery/presentation/people/filter/people_filter_page.dart';
import 'package:we_can/features/discovery/presentation/people/find_person_page.dart';
import 'package:we_can/features/discovery/presentation/people/person/person_page.dart';
import 'package:we_can/features/discovery/presentation/people/requests/connection_requests_page.dart';
import 'package:we_can/features/discovery/presentation/plan/plan_page.dart';
import 'package:we_can/features/discovery/presentation/plan_people/invite_page.dart';
import 'package:we_can/features/discovery/presentation/plan_people/plan_people_page.dart';
import 'package:we_can/features/discovery/presentation/privacy/blocked_page.dart';
import 'package:we_can/features/discovery/presentation/privacy/privacy_page.dart';
import 'package:we_can/features/discovery/presentation/profile/edit_profile_page.dart';
import 'package:we_can/features/discovery/presentation/profile/finish_profile_page.dart';
import 'package:we_can/features/discovery/presentation/profile/photos_page.dart';
import 'package:we_can/features/discovery/presentation/profile/profile_page.dart';
import 'package:we_can/features/discovery/presentation/profile/profile_part.dart';
import 'package:we_can/features/discovery/presentation/profile/profile_question_page.dart';
import 'package:we_can/features/discovery/presentation/profile/show_profile_page.dart';
import 'package:we_can/features/discovery/presentation/profile/use_photo_page.dart';
import 'package:we_can/features/discovery/presentation/saved/saved_page.dart';
import 'package:we_can/features/discovery/presentation/search/search_list_page.dart';
import 'package:we_can/features/discovery/presentation/search/search_page.dart';
import 'package:we_can/features/discovery/presentation/shell/home_shell.dart';
import 'package:we_can/features/login/domain/identity_check.dart';
import 'package:we_can/features/login/presentation/devices/devices_page.dart';
import 'package:we_can/features/login/presentation/login_providers.dart';
import 'package:we_can/features/login/presentation/methods/add_password_page.dart';
import 'package:we_can/features/login/presentation/methods/sign_in_methods_page.dart';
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
import 'package:we_can/features/settings/presentation/help/help_page.dart';
import 'package:we_can/features/settings/presentation/help/helplines_page.dart';
import 'package:we_can/features/settings/presentation/help/meeting_page.dart';
import 'package:we_can/features/settings/presentation/help/reporting_page.dart';
import 'package:we_can/features/settings/presentation/leave/leave_page.dart';
import 'package:we_can/features/settings/presentation/settings_page.dart';
import 'package:we_can/features/users/domain/account_deletion.dart';
import 'package:we_can/features/users/domain/account_names.dart';
import 'package:we_can/features/users/presentation/leaving/delete_account_page.dart';
import 'package:we_can/features/users/presentation/leaving/farewell_page.dart';
import 'package:we_can/features/users/presentation/leaving/take_break_page.dart';
import 'package:we_can/features/users/presentation/names/change_name_page.dart';
import 'package:we_can/features/users/presentation/names/change_username_page.dart';
import 'package:we_can/features/users/presentation/names/name_kind.dart';
import 'package:we_can/features/users/presentation/names/names_page.dart';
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
        builder: (context, state) => Consumer(
          builder: (context, ref, _) =>
              ref.watch(discoveryRepositoryProvider) == null
              ? _signedInScreen(
                  context,
                  onBack: () => _back(context, RouteNames.home),
                )
              : ProfilePage(
                  photoWasApproved: state.extra == _photoApproved,
                  onOpen: (part) => _openProfilePart(context, part),
                  onUsePhoto: (photo) => _usePhoto(context, photo),
                  onBack: () => _back(context, RouteNames.home),
                  onSessionEnded: () => _endSession(context),
                ),
        ),
      ),
      ..._profileRoutes,
      ..._settingsRoutes,
      GoRoute(
        path: RoutePaths.item,
        name: RouteNames.item,
        redirect: (context, state) =>
            _itemRef(state) == null ? RoutePaths.home : null,
        // Comes up over the page it was opened from, which stays as it was.
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          fullscreenDialog: true,
          child: _itemPage(context, state),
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
      GoRoute(
        path: RoutePaths.makePlan,
        name: RouteNames.makePlan,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          fullscreenDialog: true,
          child: MakePlanPage(
            community: switch (state.extra) {
              final PlanLink community => community,
              _ => null,
            },
            onOpen: (destination) => _openFromHome(context, destination),
            onClose: () => _back(context, RouteNames.home),
            onOpenPlan: (ref) => context.pushReplacementNamed(
              RouteNames.item,
              pathParameters: {'type': ref.type.name, 'id': ref.id},
            ),
            onFinishProfile: () => _finishProfile(context),
            onSessionEnded: () => _endSession(context),
          ),
        ),
      ),
      ..._planRoutes,
      ..._communityRoutes,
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
      onSignedOut: () => _leaveSignedOut(context),
      onSessionEnded: () => _endSession(context),
    );

void _leaveSignedOut(BuildContext context) {
  _forgetUnfinishedPlan(context);
  context.goNamed(RouteNames.startRegistration);
}

void _endSession(BuildContext context) {
  _forgetUnfinishedPlan(context);
  _restart(context, AppLocalizations.of(context).sessionEnded);
}

/// The next person who signs in on this phone must not find it.
void _forgetUnfinishedPlan(BuildContext context) => unawaited(
  ProviderScope.containerOf(
    context,
    listen: false,
  ).read(planFormStoreProvider)?.clear(),
);

/// Opens what was tapped on the home page. Each new screen gets its case
/// here; until then a short message says that it is not there yet.
void _openFromHome(BuildContext context, HomeDestination destination) {
  switch (destination) {
    case ProfileDestination(:final photoWasApproved):
      context.pushNamed(
        RouteNames.profile,
        extra: photoWasApproved ? _photoApproved : null,
      );
    case FinishProfileDestination():
      _openProfilePart(context, const FinishPart());
    case NamesDestination():
      _openProfilePart(context, const NamesPart());
    case ItemDestination(:final item):
      _openItem(context, ItemRef.of(item), preview: item);
    case PlanDestination(:final plan):
      _openItem(context, plan.ref);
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
    case SectionDestination(section: HomeSection.people):
      _showTab(context, HomeTab.people);
    case SectionDestination(section: HomeSection.communities):
      _showTab(context, HomeTab.communities);
    case PlansDestination():
      _showTab(context, HomeTab.plans);
    case SectionDestination(:final section):
      context.pushNamed(
        RouteNames.list,
        pathParameters: {'section': section.name},
      );
    case MakePlanDestination(:final community):
      context.pushNamed(RouteNames.makePlan, extra: community);
    case MakeCommunityDestination():
      context.pushNamed(RouteNames.makeCommunity);
    case CommunityPartDestination(:final communityId, :final part):
      context.pushNamed(part.route, pathParameters: {'id': communityId});
    case CommunityAnswerDestination(:final communityId, :final answer):
      context.pushNamed(
        RouteNames.communityAnswer,
        pathParameters: {'id': communityId, 'answer': answer.name},
      );
    case PostDestination(:final postId):
      context.pushNamed(RouteNames.post, pathParameters: {'id': postId});
    case PlanPartDestination(:final plan, :final part):
      context.pushNamed(
        part.route,
        pathParameters: {'type': plan.type.name, 'id': plan.id},
      );
    case NowDestination():
      context.pushNamed(RouteNames.now);
    case NowStartDestination():
      // The page with everybody who is free lies behind the first step.
      context
        ..pushNamed(RouteNames.now)
        ..pushNamed(RouteNames.nowStart);
    case NowRequestsDestination(:final requestId?):
      context.pushNamed(
        RouteNames.nowRequest,
        pathParameters: {'id': requestId},
      );
    case NowRequestsDestination():
      context.pushNamed(RouteNames.nowRequests);
    case PeopleRequestsDestination():
      context.pushNamed(RouteNames.peopleRequests);
    case PeopleFilterDestination():
      context.pushNamed(RouteNames.peopleFilter);
    case FindPersonDestination():
      context.pushNamed(RouteNames.findPerson);
    case ConnectedDestination():
      context.pushNamed(RouteNames.connected, extra: destination);
    case ChatDestination(:final conversationId):
      _openChat(context, conversationId);
    case NoticeDestination(:final noticeId):
      context.pushNamed(RouteNames.notice, pathParameters: {'id': noticeId});
  }
}

/// Closes the pages above the tabs and turns to [tab].
void _showTab(BuildContext context, HomeTab tab) {
  ProviderScope.containerOf(
    context,
    listen: false,
  ).read(tabToShowProvider.notifier).show(tab);
  context.goNamed(RouteNames.home);
}

void _finishProfile(BuildContext context) =>
    _openFromHome(context, const FinishProfileDestination());

void _openChat(BuildContext context, String conversationId) =>
    context.pushNamed(RouteNames.chat, pathParameters: {'id': conversationId});

/// Opens the main page of WE CAN NOW from one that lies above it.
void _seeWhoIsFree(BuildContext context) =>
    _openFromHome(context, const NowDestination());

void _openPerson(BuildContext context, String userId) =>
    _openItem(context, ItemRef(ItemType.person, userId));

/// The page of one thing. Activities and events have their own, because
/// they are planned, joined and looked after.
Widget _itemPage(BuildContext context, GoRouterState state) {
  final ref = _itemRef(state)!;
  final preview = switch (state.extra) {
    final DiscoveryItem item => item,
    _ => null,
  };
  if (ref.type == ItemType.person) {
    return PersonPage(
      userId: ref.id,
      preview: preview is Person ? preview : null,
      onOpen: (destination) => _openFromHome(context, destination),
      onClose: () => _back(context, RouteNames.home),
      onSessionEnded: () => _endSession(context),
    );
  }
  if (PlanType.of(ref.type) != null) {
    return PlanPage(
      plan: ref,
      preview: preview,
      onOpen: (destination) => _openFromHome(context, destination),
      onClose: () => _back(context, RouteNames.home),
      onSessionEnded: () => _endSession(context),
    );
  }
  if (ref.type == ItemType.community) {
    return CommunityPage(
      communityId: ref.id,
      preview: preview is Community ? preview : null,
      onOpen: (destination) => _openFromHome(context, destination),
      onClose: () => _back(context, RouteNames.home),
      onSessionEnded: () => _endSession(context),
    );
  }
  return ItemPage(
    itemRef: ref,
    preview: preview,
    onClose: () => _back(context, RouteNames.home),
    onFinishProfile: () => _finishProfile(context),
    onSessionEnded: () => _endSession(context),
  );
}

extension on PlanPart {
  String get route => switch (this) {
    PlanPart.edit => RouteNames.editPlan,
    PlanPart.requests => RouteNames.planRequests,
    PlanPart.going => RouteNames.planPeople,
    PlanPart.invite => RouteNames.planInvite,
    PlanPart.guests => RouteNames.planGuests,
    PlanPart.updates => RouteNames.planUpdates,
    PlanPart.newUpdate => RouteNames.planNewUpdate,
    PlanPart.sayWhy => RouteNames.planSayWhy,
    PlanPart.cover => RouteNames.planCover,
  };
}

/// The pages behind the page of an activity or event. The backend decides
/// who may read them, also when one is opened by its address.
final _planRoutes = [
  _planRoute(
    RoutePaths.editPlan,
    RouteNames.editPlan,
    types: PlanType.values,
    isTask: true,
    (context, plan) => MakePlanPage(
      draft: plan,
      onOpen: (destination) => _openFromHome(context, destination),
      onClose: () => _closePlanPart(context, plan),
      // The page of the plan lies under this one.
      onOpenPlan: (_) => _closePlanPart(context, plan),
      onFinishProfile: () => _finishProfile(context),
      onSessionEnded: () => _endSession(context),
    ),
  ),
  _planRoute(
    RoutePaths.planRequests,
    RouteNames.planRequests,
    types: const [PlanType.activity],
    (context, plan) => PlanPeoplePage(
      plan: plan,
      first: MemberStatus.pending,
      onOpen: (destination) => _openFromHome(context, destination),
      onBack: () => _closePlanPart(context, plan),
      onSessionEnded: () => _endSession(context),
    ),
  ),
  _planRoute(
    RoutePaths.planPeople,
    RouteNames.planPeople,
    types: const [PlanType.activity],
    (context, plan) => PlanPeoplePage(
      plan: plan,
      onOpen: (destination) => _openFromHome(context, destination),
      onBack: () => _closePlanPart(context, plan),
      onSessionEnded: () => _endSession(context),
    ),
  ),
  _planRoute(
    RoutePaths.planInvite,
    RouteNames.planInvite,
    types: const [PlanType.activity],
    (context, plan) => InvitePage(
      plan: plan,
      onOpen: (destination) => _openFromHome(context, destination),
      onBack: () => _closePlanPart(context, plan),
      onSessionEnded: () => _endSession(context),
    ),
  ),
  _planRoute(
    RoutePaths.planGuests,
    RouteNames.planGuests,
    types: const [PlanType.event],
    (context, plan) => GuestsPage(
      plan: plan,
      onBack: () => _closePlanPart(context, plan),
      onFinishProfile: () => _finishProfile(context),
      onSessionEnded: () => _endSession(context),
    ),
  ),
  _planRoute(
    RoutePaths.planUpdates,
    RouteNames.planUpdates,
    types: const [PlanType.event],
    (context, plan) => UpdatesPage(
      plan: plan,
      onBack: () => _closePlanPart(context, plan),
      onFinishProfile: () => _finishProfile(context),
      onSessionEnded: () => _endSession(context),
    ),
  ),
  for (final (path, name, saysWhy) in [
    (RoutePaths.planNewUpdate, RouteNames.planNewUpdate, false),
    (RoutePaths.planSayWhy, RouteNames.planSayWhy, true),
  ])
    _planRoute(
      path,
      name,
      types: const [PlanType.event],
      isTask: true,
      (context, plan) => WriteUpdatePage(
        plan: plan,
        saysWhy: saysWhy,
        onClose: () => _closePlanPart(context, plan),
        onFinishProfile: () => _finishProfile(context),
        onSessionEnded: () => _endSession(context),
      ),
    ),
  _planRoute(
    RoutePaths.planCover,
    RouteNames.planCover,
    types: const [PlanType.event],
    (context, plan) => CoverPage(
      plan: plan,
      onBack: () => _closePlanPart(context, plan),
      onFinishProfile: () => _finishProfile(context),
      onSessionEnded: () => _endSession(context),
    ),
  ),
];

/// One page about a plan of [types]. A task comes up from below and is
/// closed, any other page slides in.
GoRoute _planRoute(
  String path,
  String name,
  Widget Function(BuildContext context, ItemRef plan) page, {
  required List<PlanType> types,
  bool isTask = false,
}) => GoRoute(
  path: path,
  name: name,
  redirect: (context, state) => switch (_itemRef(state)) {
    final ref? when types.contains(PlanType.of(ref.type)) => null,
    _ => RoutePaths.home,
  },
  pageBuilder: (context, state) => MaterialPage(
    key: state.pageKey,
    fullscreenDialog: isTask,
    child: page(context, _itemRef(state)!),
  ),
);

/// Goes back to the page of [plan], also when only its address was opened.
void _closePlanPart(BuildContext context, ItemRef plan) => context.canPop()
    ? context.pop()
    : context.goNamed(
        RouteNames.item,
        pathParameters: {'type': plan.type.name, 'id': plan.id},
      );

extension on CommunityPart {
  String get route => switch (this) {
    CommunityPart.about => RouteNames.communityAbout,
    CommunityPart.people => RouteNames.communityPeople,
    CommunityPart.requests => RouteNames.communityRequests,
    CommunityPart.invite => RouteNames.communityInvite,
    CommunityPart.plans => RouteNames.communityPlans,
    CommunityPart.write => RouteNames.writePost,
    CommunityPart.edit => RouteNames.editCommunity,
    CommunityPart.cover => RouteNames.communityCover,
    CommunityPart.draft => RouteNames.communityDraft,
  };
}

/// Making a community, and the pages behind the page of one. The backend
/// decides who may read or change it, also when one is opened by its
/// address.
final _communityRoutes = [
  _communityRoute(
    RoutePaths.makeCommunity,
    RouteNames.makeCommunity,
    isTask: true,
    (context, state) => _makeCommunity(context),
  ),
  _communityRoute(
    RoutePaths.communityDraft,
    RouteNames.communityDraft,
    isTask: true,
    (context, state) => _makeCommunity(context, draftId: _id(state)),
  ),
  _communityRoute(
    RoutePaths.communityAbout,
    RouteNames.communityAbout,
    (context, state) => CommunityAboutPage(
      communityId: _id(state),
      onOpen: (destination) => _openFromHome(context, destination),
      onBack: () => _closeCommunityPart(context, _id(state)),
      onSessionEnded: () => _endSession(context),
    ),
  ),
  for (final (path, name, first) in [
    (
      RoutePaths.communityPeople,
      RouteNames.communityPeople,
      CommunityPeopleList.accepted,
    ),
    (
      RoutePaths.communityRequests,
      RouteNames.communityRequests,
      CommunityPeopleList.pending,
    ),
  ])
    _communityRoute(
      path,
      name,
      (context, state) => CommunityPeoplePage(
        communityId: _id(state),
        first: first,
        onOpen: (destination) => _openFromHome(context, destination),
        onBack: () => _closeCommunityPart(context, _id(state)),
        onSessionEnded: () => _endSession(context),
      ),
    ),
  _communityRoute(
    RoutePaths.communityInvite,
    RouteNames.communityInvite,
    isTask: true,
    (context, state) => CommunityInvitePage(
      communityId: _id(state),
      onOpen: (destination) => _openFromHome(context, destination),
      onClose: () => _closeCommunityPart(context, _id(state)),
      onSessionEnded: () => _endSession(context),
    ),
  ),
  _communityRoute(
    RoutePaths.communityPlans,
    RouteNames.communityPlans,
    (context, state) => CommunityPlansPage(
      communityId: _id(state),
      onOpen: (destination) => _openFromHome(context, destination),
      onBack: () => _closeCommunityPart(context, _id(state)),
      onSessionEnded: () => _endSession(context),
    ),
  ),
  _communityRoute(
    RoutePaths.writePost,
    RouteNames.writePost,
    isTask: true,
    (context, state) => WritePostPage(
      communityId: _id(state),
      onClose: () => _closeCommunityPart(context, _id(state)),
      onFinishProfile: () => _finishProfile(context),
      onSessionEnded: () => _endSession(context),
    ),
  ),
  _communityRoute(
    RoutePaths.editCommunity,
    RouteNames.editCommunity,
    (context, state) => EditCommunityPage(
      communityId: _id(state),
      onOpen: (destination) => _openFromHome(context, destination),
      onBack: () => _closeCommunityPart(context, _id(state)),
      onSessionEnded: () => _endSession(context),
    ),
  ),
  _communityRoute(
    RoutePaths.communityAnswer,
    RouteNames.communityAnswer,
    isTask: true,
    isKnown: (state) => _answer(state) != null,
    (context, state) => CommunityAnswerPage(
      communityId: _id(state),
      answer: _answer(state)!,
      onClose: () => _closeCommunityPart(context, _id(state)),
      onFinishProfile: () => _finishProfile(context),
      onSessionEnded: () => _endSession(context),
    ),
  ),
  _communityRoute(
    RoutePaths.communityCover,
    RouteNames.communityCover,
    (context, state) => CommunityCoverPage(
      communityId: _id(state),
      onBack: () => _closeCommunityPart(context, _id(state)),
      onFinishProfile: () => _finishProfile(context),
      onSessionEnded: () => _endSession(context),
    ),
  ),
  _communityRoute(
    RoutePaths.post,
    RouteNames.post,
    (context, state) => PostPage(
      postId: _id(state),
      onOpen: (destination) => _openFromHome(context, destination),
      onBack: () => _back(context, RouteNames.home),
      onSessionEnded: () => _endSession(context),
    ),
  ),
];

Widget _makeCommunity(BuildContext context, {String? draftId}) =>
    MakeCommunityPage(
      draftId: draftId,
      onOpen: (destination) => _openFromHome(context, destination),
      onClose: () => _back(context, RouteNames.home),
      // The page of a draft lies under this one.
      onOpenCommunity: (id) => draftId != null
          ? _closeCommunityPart(context, id)
          : context.pushReplacementNamed(
              RouteNames.item,
              pathParameters: {'type': ItemType.community.name, 'id': id},
            ),
      onFinishProfile: () => _finishProfile(context),
      onSessionEnded: () => _endSession(context),
    );

/// One page about communities. A task comes up from below and is closed,
/// any other page slides in.
GoRoute _communityRoute(
  String path,
  String name,
  Widget Function(BuildContext context, GoRouterState state) page, {
  bool isTask = false,
  bool Function(GoRouterState state)? isKnown,
}) => GoRoute(
  path: path,
  name: name,
  redirect: (context, state) => isKnown?.call(state) ?? true
      ? _onlyWithDiscovery(context, state)
      : RoutePaths.home,
  pageBuilder: (context, state) => MaterialPage(
    key: state.pageKey,
    fullscreenDialog: isTask,
    child: page(context, state),
  ),
);

String _id(GoRouterState state) => state.pathParameters['id']!;

CommunityAnswer? _answer(GoRouterState state) =>
    CommunityAnswer.values.asNameMap()[state.pathParameters['answer']];

/// Goes back to the page of the community, also when only its address was
/// opened.
void _closeCommunityPart(BuildContext context, String id) => context.canPop()
    ? context.pop()
    : context.goNamed(
        RouteNames.item,
        pathParameters: {'type': ItemType.community.name, 'id': id},
      );

/// Marks the profile opened by the news that the photo was approved.
const _photoApproved = 'photoApproved';

void _openProfilePart(BuildContext context, ProfilePart part) {
  switch (part) {
    case EditPart():
      context.pushNamed(RouteNames.editProfile);
    case QuestionPart(:final question):
      context.pushNamed(
        RouteNames.profileQuestion,
        pathParameters: {'question': question.name},
      );
    case PhotosPart():
      context.pushNamed(RouteNames.profilePhotos);
    case NamesPart():
      context.pushNamed(RouteNames.names);
    case FinishPart():
      context.pushNamed(RouteNames.finishProfile);
    case ShowPart():
      context.pushNamed(RouteNames.showProfile);
    case SettingsPart():
      context.pushNamed(RouteNames.settings);
  }
}

Future<bool> _usePhoto(BuildContext context, ChosenPhoto photo) async =>
    await context.pushNamed<bool>(RouteNames.usePhoto, extra: photo) ?? false;

/// The pages behind the person's own profile.
final _profileRoutes = [
  GoRoute(
    path: RoutePaths.editProfile,
    name: RouteNames.editProfile,
    redirect: _onlyWithDiscovery,
    builder: (context, state) => EditProfilePage(
      onOpen: (part) => _openProfilePart(context, part),
      onBack: () => _back(context, RouteNames.profile),
      onSessionEnded: () => _endSession(context),
    ),
  ),
  _profileTask(
    RoutePaths.profileQuestion,
    RouteNames.profileQuestion,
    isKnown: (state) => ProfileQuestion.values.asNameMap().containsKey(
      state.pathParameters['question'],
    ),
    fallback: RoutePaths.editProfile,
    (context, state) => ProfileQuestionPage(
      question: ProfileQuestion.values.byName(
        state.pathParameters['question']!,
      ),
      onClose: () => _back(context, RouteNames.editProfile),
      onFinishProfile: () => _finishProfile(context),
      onSessionEnded: () => _endSession(context),
    ),
  ),
  GoRoute(
    path: RoutePaths.profilePhotos,
    name: RouteNames.profilePhotos,
    redirect: _onlyWithDiscovery,
    builder: (context, state) => PhotosPage(
      onUsePhoto: (photo) => _usePhoto(context, photo),
      onBack: () => _back(context, RouteNames.profile),
      onFinishProfile: () => _finishProfile(context),
      onSessionEnded: () => _endSession(context),
    ),
  ),
  _profileTask(
    RoutePaths.usePhoto,
    RouteNames.usePhoto,
    // The picture stays on the phone and travels in memory only.
    isKnown: (state) => state.extra is ChosenPhoto,
    fallback: RoutePaths.profilePhotos,
    (context, state) => UsePhotoPage(
      photo: state.extra! as ChosenPhoto,
      onDone: ({required wasSent}) => context.canPop()
          ? context.pop(wasSent)
          : context.goNamed(RouteNames.profilePhotos),
      onSessionEnded: () => _endSession(context),
    ),
  ),
  _profileTask(
    RoutePaths.finishProfile,
    RouteNames.finishProfile,
    (context, state) => FinishProfilePage(
      onUsePhoto: (photo) => _usePhoto(context, photo),
      onClose: () => _back(context, RouteNames.home),
      onSeeProfile: () => context.pushReplacementNamed(RouteNames.profile),
      onSessionEnded: () => _endSession(context),
    ),
  ),
  _profileTask(
    RoutePaths.showProfile,
    RouteNames.showProfile,
    (context, state) => ShowProfilePage(
      onClose: () => _back(context, RouteNames.profile),
      onFinishProfile: () =>
          context.pushReplacementNamed(RouteNames.finishProfile),
      onSessionEnded: () => _endSession(context),
    ),
  ),
  GoRoute(
    path: RoutePaths.names,
    name: RouteNames.names,
    redirect: _onlyWithDiscovery,
    builder: (context, state) => NamesPage(
      onChange: (kind, names) => context.pushNamed(
        RouteNames.changeName,
        pathParameters: {'kind': kind.name},
        extra: names,
      ),
      onBack: () => _back(context, RouteNames.profile),
      onSessionEnded: () => _endSession(context),
    ),
  ),
  _profileTask(
    RoutePaths.changeName,
    RouteNames.changeName,
    // The names travel in memory only. Opened without them, the page that
    // reads them comes first.
    isKnown: (state) =>
        state.extra is AccountNames &&
        NameKind.values.asNameMap().containsKey(state.pathParameters['kind']),
    fallback: RoutePaths.names,
    (context, state) {
      final names = state.extra! as AccountNames;
      void close() => _back(context, RouteNames.names);
      void end() => _endSession(context);
      return switch (NameKind.values.byName(state.pathParameters['kind']!)) {
        NameKind.displayName => ChangeNamePage(
          names: names,
          onClose: close,
          onSessionEnded: end,
        ),
        NameKind.username => ChangeUsernamePage(
          names: names,
          onClose: close,
          onSessionEnded: end,
        ),
      };
    },
  ),
];

/// The settings and everything behind them.
final _settingsRoutes = [
  _settingsPage(
    RoutePaths.settings,
    RouteNames.settings,
    (context, state) => SettingsPage(
      onOpen: (group) => context.pushNamed(switch (group) {
        SettingsGroup.alerts => RouteNames.alerts,
        SettingsGroup.privacy => RouteNames.privacy,
        SettingsGroup.signIn => RouteNames.signInMethods,
        SettingsGroup.help => RouteNames.help,
        SettingsGroup.leave => RouteNames.leave,
      }),
      onBack: () => _back(context, RouteNames.profile),
    ),
  ),
  _settingsPage(
    RoutePaths.alerts,
    RouteNames.alerts,
    (context, state) => AlertsPage(
      onQuietHours: () => context.pushNamed(RouteNames.quietHours),
      onBack: () => _back(context, RouteNames.settings),
      onSessionEnded: () => _endSession(context),
    ),
  ),
  _settingsPage(
    RoutePaths.quietHours,
    RouteNames.quietHours,
    (context, state) => QuietHoursPage(
      onBack: () => _back(context, RouteNames.alerts),
      onSessionEnded: () => _endSession(context),
    ),
  ),
  _settingsPage(
    RoutePaths.privacy,
    RouteNames.privacy,
    (context, state) => PrivacyPage(
      onOpen: (part) => _openProfilePart(context, part),
      onBlocked: () => context.pushNamed(RouteNames.blockedPeople),
      onBack: () => _back(context, RouteNames.settings),
      onSessionEnded: () => _endSession(context),
    ),
  ),
  _settingsPage(
    RoutePaths.blockedPeople,
    RouteNames.blockedPeople,
    (context, state) => BlockedPage(
      onBack: () => _back(context, RouteNames.privacy),
      onFinishProfile: () => _finishProfile(context),
      onSessionEnded: () => _endSession(context),
    ),
  ),
  _settingsPage(
    RoutePaths.signInMethods,
    RouteNames.signInMethods,
    (context, state) => SignInMethodsPage(
      onAddPassword: () => context.pushNamed(RouteNames.addPassword),
      onChangePassword: () => context.pushNamed(RouteNames.resetPassword),
      onDevices: () => context.pushNamed(RouteNames.devices),
      onConfirmIdentity: () => _confirmIdentity(context),
      onBack: () => _back(context, RouteNames.settings),
      onSessionEnded: () => _endSession(context),
    ),
  ),
  _profileTask(
    RoutePaths.addPassword,
    RouteNames.addPassword,
    (context, state) => AddPasswordPage(
      onConfirmIdentity: () => _confirmIdentity(context),
      onClose: () => _back(context, RouteNames.signInMethods),
      onSessionEnded: () => _endSession(context),
    ),
  ),
  _settingsPage(
    RoutePaths.devices,
    RouteNames.devices,
    (context, state) => DevicesPage(
      onConfirmIdentity: () => _confirmIdentity(context),
      onBack: () => _back(context, RouteNames.signInMethods),
      onSessionEnded: () => _endSession(context),
    ),
  ),
  _settingsPage(
    RoutePaths.help,
    RouteNames.help,
    (context, state) => HelpPage(
      onOpen: (part) => context.pushNamed(switch (part) {
        HelpPart.helplines => RouteNames.helplines,
        HelpPart.meeting => RouteNames.meeting,
        HelpPart.reporting => RouteNames.reporting,
      }),
      onBack: () => _back(context, RouteNames.settings),
    ),
  ),
  _settingsPage(
    RoutePaths.helplines,
    RouteNames.helplines,
    (context, state) =>
        HelplinesPage(onBack: () => _back(context, RouteNames.help)),
  ),
  _settingsPage(
    RoutePaths.meeting,
    RouteNames.meeting,
    (context, state) =>
        MeetingPage(onBack: () => _back(context, RouteNames.help)),
  ),
  _settingsPage(
    RoutePaths.reporting,
    RouteNames.reporting,
    (context, state) =>
        ReportingPage(onBack: () => _back(context, RouteNames.help)),
  ),
  _settingsPage(
    RoutePaths.leave,
    RouteNames.leave,
    (context, state) => LeavePage(
      onSignOut: () async {
        await _signOut(context);
        if (context.mounted) _leaveSignedOut(context);
      },
      onBreak: () => context.pushNamed(RouteNames.takeBreak),
      onDelete: () => context.pushNamed(RouteNames.deleteAccount),
      onBack: () => _back(context, RouteNames.settings),
    ),
  ),
  _settingsPage(
    RoutePaths.takeBreak,
    RouteNames.takeBreak,
    (context, state) => TakeBreakPage(
      onStarted: () => _sayFarewell(context, const _Farewell()),
      onConfirmIdentity: () => _confirmIdentity(context),
      onBack: () => _back(context, RouteNames.leave),
      onSessionEnded: () => _endSession(context),
    ),
  ),
  _settingsPage(
    RoutePaths.deleteAccount,
    RouteNames.deleteAccount,
    (context, state) => DeleteAccountPage(
      onDeleted: (deletion, name) =>
          _sayFarewell(context, _Farewell(deletion: deletion, name: name)),
      onBreak: () => context.pushReplacementNamed(RouteNames.takeBreak),
      onConfirmIdentity: () => _confirmIdentity(context),
      onBack: () => _back(context, RouteNames.leave),
      onSessionEnded: () => _endSession(context),
    ),
  ),
  GoRoute(
    path: RoutePaths.farewell,
    name: RouteNames.farewell,
    // What it says travels in memory only.
    redirect: (context, state) =>
        state.extra is _Farewell ? null : RoutePaths.startRegistration,
    builder: (context, state) {
      final farewell = state.extra! as _Farewell;
      void done() => _leaveSignedOut(context);
      return switch (farewell.deletion) {
        null => FarewellPage.forBreak(onDone: done),
        final deletion => FarewellPage.forDeletion(
          deletion: deletion,
          name: farewell.name,
          onDone: done,
        ),
      };
    },
  ),
  _settingsPage(
    RoutePaths.notice,
    RouteNames.notice,
    (context, state) => NoticePage(
      noticeId: _id(state),
      onBack: () => _back(context, RouteNames.home),
      onSessionEnded: () => _endSession(context),
    ),
  ),
];

GoRoute _settingsPage(
  String path,
  String name,
  Widget Function(BuildContext context, GoRouterState state) page,
) => GoRoute(
  path: path,
  name: name,
  redirect: _onlyWithDiscovery,
  builder: page,
);

/// What the last page after leaving says. Without a [deletion] it was a
/// break.
final class _Farewell {
  const _Farewell({this.deletion, this.name});

  final AccountDeletion? deletion;
  final String? name;
}

/// Forgets the ended session on this phone, then says goodbye.
Future<void> _sayFarewell(BuildContext context, _Farewell farewell) async {
  await _signOut(context);
  if (context.mounted) context.goNamed(RouteNames.farewell, extra: farewell);
}

Future<void> _signOut(BuildContext context) => ProviderScope.containerOf(
  context,
  listen: false,
).read(loginRepositoryProvider).signOut();

/// Asks the person to sign in once more. Returns whether it was the owner
/// of the account, and explains anything else but a closed page.
Future<bool> _confirmIdentity(BuildContext context) async {
  final strings = AppLocalizations.of(context);
  String? problem;
  try {
    final check = await ProviderScope.containerOf(
      context,
      listen: false,
    ).read(loginRepositoryProvider).confirmIdentity();
    switch (check) {
      case IdentityCheck.confirmed:
        return true;
      case IdentityCheck.cancelled:
        return false;
      case IdentityCheck.otherAccount:
        problem = strings.identityOther;
    }
  } on AppException {
    problem = strings.identityFailed;
  }
  if (context.mounted) _showMessage(context, problem);
  return false;
}

/// Something to do about the profile, which comes up from below. Without
/// what it needs the page at [fallback] opens instead.
GoRoute _profileTask(
  String path,
  String name,
  Widget Function(BuildContext context, GoRouterState state) page, {
  bool Function(GoRouterState state)? isKnown,
  String fallback = RoutePaths.profile,
}) => GoRoute(
  path: path,
  name: name,
  redirect: (context, state) =>
      _onlyWithDiscovery(context, state) ??
      (isKnown?.call(state) ?? true ? null : fallback),
  pageBuilder: (context, state) => MaterialPage(
    key: state.pageKey,
    fullscreenDialog: true,
    child: page(context, state),
  ),
);

/// Until the home page is connected to the backend there is no profile to
/// change.
String? _onlyWithDiscovery(BuildContext context, GoRouterState state) =>
    ProviderScope.containerOf(
          context,
          listen: false,
        ).read(discoveryRepositoryProvider) ==
        null
    ? RoutePaths.home
    : null;

/// WE CAN NOW. Every page can be opened by its address alone; what a list
/// knew already is passed along so that a page shows at once.
final _nowRoutes = [
  GoRoute(
    path: RoutePaths.now,
    name: RouteNames.now,
    builder: (context, state) => NowPage(
      onOpenPerson: (free) => context.pushNamed(
        RouteNames.freePerson,
        pathParameters: {'id': free.sessionId},
        extra: free,
      ),
      onOpenItem: (item) => _openItem(context, ItemRef.of(item), preview: item),
      onOpenRequests: () => context.pushNamed(RouteNames.nowRequests),
      onStart: () => context.pushNamed(RouteNames.nowStart),
      onOpenChat: (id) => _openChat(context, id),
      onClose: () => _back(context, RouteNames.home),
      onFinishProfile: () => _finishProfile(context),
      onSessionEnded: () => _endSession(context),
    ),
  ),
  GoRoute(
    path: RoutePaths.nowStart,
    name: RouteNames.nowStart,
    pageBuilder: (context, state) => MaterialPage(
      key: state.pageKey,
      fullscreenDialog: true,
      child: NowStartPage(
        onClose: () => _back(context, RouteNames.now),
        onFinishProfile: () => _finishProfile(context),
        onSessionEnded: () => _endSession(context),
      ),
    ),
  ),
  GoRoute(
    path: RoutePaths.freePerson,
    name: RouteNames.freePerson,
    pageBuilder: (context, state) => MaterialPage(
      key: state.pageKey,
      fullscreenDialog: true,
      child: FreePersonPage(
        sessionId: state.pathParameters['id']!,
        preview: switch (state.extra) {
          final FreePerson free => free,
          _ => null,
        },
        onOpenProfile: (userId) => _openPerson(context, userId),
        onSeeOthers: () => _back(context, RouteNames.now),
        onClose: () => _back(context, RouteNames.now),
        onFinishProfile: () => _finishProfile(context),
        onSessionEnded: () => _endSession(context),
      ),
    ),
  ),
  GoRoute(
    path: RoutePaths.nowRequests,
    name: RouteNames.nowRequests,
    builder: (context, state) => RequestsPage(
      onOpenProfile: (userId) => _openPerson(context, userId),
      onOpenChat: (id) => _openChat(context, id),
      onBack: () => _back(context, RouteNames.now),
      onFinishProfile: () => _finishProfile(context),
      onSessionEnded: () => _endSession(context),
    ),
  ),
  GoRoute(
    path: RoutePaths.nowRequest,
    name: RouteNames.nowRequest,
    builder: (context, state) => RequestPage(
      requestId: state.pathParameters['id']!,
      onOpenProfile: (userId) => _openPerson(context, userId),
      onOpenChat: (id) => _openChat(context, id),
      onSeeOthers: () => _seeWhoIsFree(context),
      onBack: () => _back(context, RouteNames.nowRequests),
      onFinishProfile: () => _finishProfile(context),
      onSessionEnded: () => _endSession(context),
    ),
  ),
  GoRoute(
    path: RoutePaths.peopleRequests,
    name: RouteNames.peopleRequests,
    redirect: _onlyWithDiscovery,
    builder: (context, state) => ConnectionRequestsPage(
      onOpen: (destination) => _openFromHome(context, destination),
      // The People tab lies under this page.
      onLookAtPeople: () => _back(context, RouteNames.home),
      onBack: () => _back(context, RouteNames.home),
      onSessionEnded: () => _endSession(context),
    ),
  ),
  GoRoute(
    path: RoutePaths.findPerson,
    name: RouteNames.findPerson,
    redirect: _onlyWithDiscovery,
    builder: (context, state) => FindPersonPage(
      onOpen: (destination) => _openFromHome(context, destination),
      onClose: () => _back(context, RouteNames.home),
      onSessionEnded: () => _endSession(context),
    ),
  ),
  _profileTask(
    RoutePaths.peopleFilter,
    RouteNames.peopleFilter,
    (context, state) =>
        PeopleFilterPage(onClose: () => _back(context, RouteNames.home)),
  ),
  _profileTask(
    RoutePaths.connected,
    RouteNames.connected,
    // Who it is about travels in memory only, never in the address.
    isKnown: (state) => state.extra is ConnectedDestination,
    fallback: RoutePaths.home,
    (context, state) {
      final news = state.extra! as ConnectedDestination;
      return ConnectedPage(
        news: news,
        onSayHello: () => context.pushReplacementNamed(
          RouteNames.chat,
          pathParameters: {'id': news.conversationId},
        ),
        onClose: () => _back(context, RouteNames.home),
      );
    },
  ),
  GoRoute(
    path: RoutePaths.chat,
    name: RouteNames.chat,
    builder: (context, state) => ChatPage(
      conversationId: state.pathParameters['id']!,
      onOpen: (destination) => _openFromHome(context, destination),
      onBack: () => _back(context, RouteNames.home),
      onSessionEnded: () => _endSession(context),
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

/// Which list the address names, or null for an unknown one. People and
/// communities have a tab of their own, with more than a list.
HomeSection? _section(GoRouterState state) {
  final section = HomeSection.values
      .asNameMap()[state.pathParameters['section']];
  return switch (section) {
    HomeSection.people || HomeSection.communities => null,
    _ => section,
  };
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
