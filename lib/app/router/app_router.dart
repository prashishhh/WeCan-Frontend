import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/app/router/route_names.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/preview/style_guide_screen.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/layout/we_can_scaffold.dart';
import 'package:we_can/features/registration/presentation/about/about_you_screen.dart';
import 'package:we_can/features/registration/presentation/agreements/agreements_screen.dart';
import 'package:we_can/features/registration/presentation/password/create_password_screen.dart';
import 'package:we_can/features/registration/presentation/registration_step_outcome.dart';
import 'package:we_can/features/registration/presentation/start/start_registration_page.dart';
import 'package:we_can/features/registration/presentation/username/choose_username_screen.dart';
import 'package:we_can/features/registration/presentation/verify/verify_code_args.dart';
import 'package:we_can/features/registration/presentation/verify/verify_code_screen.dart';
import 'package:we_can/features/welcome/presentation/launch/launch_screen.dart';

/// Supplies the app's router and disposes of it with the app.
final appRouterProvider = Provider<GoRouter>((ref) {
  final router = createAppRouter();
  ref.onDispose(router.dispose);
  return router;
});

/// Builds the router. The app opens on the launch flow, which hands over
/// to the screen that starts registration or sign-in.
GoRouter createAppRouter({String initialLocation = RoutePaths.launch}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: RoutePaths.launch,
        name: RouteNames.launch,
        // No transition: the launch flow fades into the next screen itself.
        pageBuilder: (context, state) => NoTransitionPage(
          child: LaunchScreen(
            onDone: () => context.goNamed(RouteNames.startRegistration),
          ),
        ),
      ),
      GoRoute(
        path: RoutePaths.startRegistration,
        name: RouteNames.startRegistration,
        // TODO(prashishhh): connect sign-in and the Apple and Google
        // buttons once those features exist; they do nothing for now.
        builder: (context, state) => StartRegistrationPage(
          onCodeSent: (args) =>
              context.pushNamed(RouteNames.verifyCode, extra: args),
          onSignIn: (loginHint) {},
          onProvider: (provider) {},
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
            // A resumed sign-up also starts at About you; saving it again
            // lets the server name the step after it.
            onVerified: (result) => _openStep(
              context,
              result.nextStep == 'resumeRegistration'
                  ? 'personalDetails'
                  : result.nextStep,
              replace: true,
            ),
            // TODO(prashishhh): open the sign-in page with this login_hint.
            onSignIn: (loginHint) {},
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
        path: RoutePaths.agreements,
        name: RouteNames.agreements,
        builder: (context, state) => AgreementsScreen(
          onBack: () => _back(context, RouteNames.chooseUsername),
          onSaved: (nextStep) => _openStep(context, nextStep),
          onDetour: (detour) => _detour(context, detour),
        ),
      ),
      GoRoute(
        path: RoutePaths.createPassword,
        name: RouteNames.createPassword,
        builder: (context, state) => CreatePasswordScreen(
          onBack: () => _back(context, RouteNames.agreements),
          // TODO(prashishhh): open the sign-in page once it is built.
          onCreated: () =>
              _restart(context, AppLocalizations.of(context).accountCreated),
          onAgreementsChanged: () => context.goNamed(RouteNames.agreements),
          onDetour: (detour) => _detour(context, detour),
        ),
      ),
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
    'consents' => RouteNames.agreements,
    'complete' => RouteNames.createPassword,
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
      _restart(context, strings.reviewRequired);
  }
}

/// Shows [message] and goes back to Get started.
void _restart(BuildContext context, String message) {
  _showMessage(context, message);
  context.goNamed(RouteNames.startRegistration);
}
