import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/layout/we_can_scaffold.dart';

class FoundationScreen extends StatelessWidget {
  const FoundationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    return WeCanScaffold(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(strings.appName, style: textTheme.headlineLarge),
          ),
          const SizedBox(height: AppSpacing.small),
          Text(strings.tagline, style: textTheme.titleLarge),
          const SizedBox(height: AppSpacing.extraLarge),
          Text(strings.foundationStatus, style: textTheme.bodyLarge),
          const SizedBox(height: AppSpacing.small),
          Text(strings.foundationDetails, style: textTheme.bodyMedium),
          const SizedBox(height: AppSpacing.large),
          WeCanButton(
            label: strings.verifyAction,
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(strings.verificationMessage)),
              );
            },
          ),
          if (kDebugMode) ...[
            const SizedBox(height: AppSpacing.smallMedium),
            WeCanButton(
              label: strings.viewStyles,
              kind: WeCanButtonKind.secondary,
              onPressed: () => context.push('/styles'),
            ),
          ],
        ],
      ),
    );
  }
}
