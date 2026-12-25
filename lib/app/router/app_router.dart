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
            onVerified: (result) => switch (result.nextStep) {
              'username' => context.goNamed(RouteNames.chooseUsername),
              'personalDetails' ||
              'resumeRegistration' => context.goNamed(RouteNames.aboutYou),
              _ => _showMessage(
                context,
                AppLocalizations.of(context).verifiedNextSoon,
              ),
            },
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
          void restart(String message) {
            _showMessage(context, message);
            context.goNamed(RouteNames.startRegistration);
          }

          return AboutYouScreen(
            // The code is used up, so back starts over at Get started.
            onBack: () => context.goNamed(RouteNames.startRegistration),
            onSaved: (nextStep) => nextStep == 'username'
                ? context.pushNamed(RouteNames.chooseUsername)
                // TODO(prashishhh): open Agreements once it is built.
                : _showMessage(context, strings.usernameSavedNextSoon),
            onSessionExpired: () => restart(strings.sessionExpired),
            onIneligible: () => restart(strings.signUpClosedAge),
          );
        },
      ),
      GoRoute(
        path: RoutePaths.chooseUsername,
        name: RouteNames.chooseUsername,
        builder: (context, state) {
          final strings = AppLocalizations.of(context);
          void restart(String message) {
            _showMessage(context, message);
            context.goNamed(RouteNames.startRegistration);
          }

          return ChooseUsernameScreen(
            onBack: () => context.canPop()
                ? context.pop()
                : context.goNamed(RouteNames.aboutYou),
            // TODO(prashishhh): open the Agreements screen once it is built.
            onSaved: (nextStep) =>
                _showMessage(context, strings.usernameSavedNextSoon),
            onStepRequired: () {
              _showMessage(context, strings.personalDetailsNeeded);
              context.goNamed(RouteNames.aboutYou);
            },
            onSessionExpired: () => restart(strings.sessionExpired),
          );
        },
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
