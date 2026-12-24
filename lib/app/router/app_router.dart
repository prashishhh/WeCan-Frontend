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
import 'package:we_can/features/foundation/presentation/screens/foundation_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final router = createAppRouter();
  ref.onDispose(router.dispose);
  return router;
});

GoRouter createAppRouter({String initialLocation = RoutePaths.foundation}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: RoutePaths.foundation,
        name: RouteNames.foundation,
        builder: (context, state) => const FoundationScreen(),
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
              onPressed: () => context.goNamed(RouteNames.foundation),
            ),
          ],
        ),
      );
    },
  );
}
