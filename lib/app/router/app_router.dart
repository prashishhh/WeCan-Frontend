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
import 'package:we_can/features/registration/presentation/start/start_registration_screen.dart';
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
        // TODO(prashishhh): connect these to the registration and sign-in
        // API once those features exist; they do nothing for now.
        builder: (context, state) => StartRegistrationScreen(
          onCreateAccount: (destination, channel) {},
          onSignIn: (loginHint) {},
          onProvider: (provider) {},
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
