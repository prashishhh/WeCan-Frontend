import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/round_icon_button.dart';
import 'package:we_can/design_system/widgets/feedback/page_message.dart';
import 'package:we_can/design_system/widgets/feedback/skeleton.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/features/discovery/presentation/profile/profile_controller.dart';

/// Loads the person's own profile for a page that needs it, and stands in
/// for the page until then. Says so when it does not load.
class ProfileFrame extends ConsumerWidget {
  const ProfileFrame({
    required this.onBack,
    required this.onSessionEnded,
    required this.builder,
    this.isStep = false,
    super.key,
  });

  final VoidCallback onBack;
  final VoidCallback onSessionEnded;

  /// Whether the way out leads back instead of closing the page.
  final bool isStep;
  final Widget Function(BuildContext context, ProfileData data) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(profileControllerProvider, (_, next) {
      if (next.error case AppException(failure: AppFailure.unauthorized)) {
        onSessionEnded();
      }
    });
    final state = ref.watch(profileControllerProvider);
    final data = state.value;
    if (data != null) return builder(context, data);
    final error = state.error;
    return error == null || state.isLoading
        ? _Loading(isStep: isStep, onBack: onBack)
        : _Problem(
            error: error,
            isStep: isStep,
            onBack: onBack,
            onRetry: () => ref.invalidate(profileControllerProvider),
          );
  }
}

class _Out extends StatelessWidget {
  const _Out({required this.isStep, required this.onBack});

  final bool isStep;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.medium,
          vertical: AppSpacing.extraSmall,
        ),
        child: RoundIconButton(
          icon: isStep ? AppIcons.back : AppIcons.close,
          label: isStep ? strings.backLabel : strings.close,
          onTap: onBack,
        ),
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading({required this.isStep, required this.onBack});

  final bool isStep;
  final VoidCallback onBack;

  static const _lines = [(200.0, 48.0), (150.0, 24.0), (320.0, 18.0)];

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Out(isStep: isStep, onBack: onBack),
          const SizedBox(height: AppSpacing.large),
          Skeleton(
            label: AppLocalizations.of(context).homeLoading,
            child: PageInset(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.medium,
                children: [
                  for (final (width, height) in [..._lines, ..._lines.skip(1)])
                    FractionallySizedBox(
                      widthFactor: width / _lines.last.$1,
                      child: SkeletonBox(
                        height: height,
                        radius: AppRadius.small,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _Problem extends StatelessWidget {
  const _Problem({
    required this.error,
    required this.isStep,
    required this.onBack,
    required this.onRetry,
  });

  final Object error;
  final bool isStep;
  final VoidCallback onBack;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final error = this.error;
    final isOffline =
        error is AppException &&
        (error.failure == AppFailure.networkUnavailable ||
            error.failure == AppFailure.timeout);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _Out(isStep: isStep, onBack: onBack),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  child: PageInset(
                    child: PageMessage(
                      title: isOffline
                          ? strings.offlineTitle
                          : strings.homeFailedTitle,
                      message: isOffline
                          ? strings.offlineBody
                          : strings.homeFailedBody,
                      actionLabel: strings.tryAgain,
                      onAction: onRetry,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
