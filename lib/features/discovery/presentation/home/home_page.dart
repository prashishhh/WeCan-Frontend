import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/widgets/feedback/message_view.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/features/discovery/presentation/area/area_picker.dart';
import 'package:we_can/features/discovery/presentation/home/home_controller.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/home/widgets/home_content.dart';
import 'package:we_can/features/discovery/presentation/home/widgets/home_skeleton.dart';

/// The first screen after signing in: what is on near the person. Shows an
/// outline while it loads, and what went wrong when it cannot.
///
/// Behind the phone's clock and battery the page is always solid.
class HomePage extends ConsumerWidget {
  const HomePage({
    required this.onOpen,
    required this.onSessionEnded,
    this.scrollController,
    super.key,
  });

  final ValueChanged<HomeDestination> onOpen;

  /// Called when the server no longer accepts the session.
  final VoidCallback onSessionEnded;
  final ScrollController? scrollController;

  Future<void> _chooseArea(BuildContext context, WidgetRef ref) async {
    final choice = await showAreaPicker(
      context,
      isAway: ref.read(chosenAreaProvider) != null,
    );
    if (choice == null || !context.mounted) return;
    ref.read(chosenAreaProvider.notifier).choose(choice.area);
  }

  Future<void> _refresh(BuildContext context, WidgetRef ref) async {
    final worked = await ref.read(homeControllerProvider.notifier).refresh();
    if (worked || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).refreshFailed)),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(homeControllerProvider, (_, next) {
      if (next.error case AppException(failure: AppFailure.unauthorized)) {
        onSessionEnded();
      }
    });
    final state = ref.watch(homeControllerProvider);
    final data = state.value;
    return ColoredBox(
      color: Theme.of(context).colorScheme.surface,
      child: SafeArea(
        bottom: false,
        child: switch (state) {
          // Another area is another page, so the old one does not linger.
          _ when state.isReloading => const HomeSkeleton(),
          _ when data != null => RefreshIndicator.adaptive(
            onRefresh: () => _refresh(context, ref),
            child: HomeContent(
              data: data,
              scrollController: scrollController,
              onOpen: onOpen,
              onChangeArea: () => _chooseArea(context, ref),
            ),
          ),
          AsyncError(:final error) when !state.isLoading => _HomeProblem(
            failure: error is AppException
                ? error.failure
                : AppFailure.unexpected,
            onRetry: () => ref.invalidate(homeControllerProvider),
          ),
          _ => const HomeSkeleton(),
        },
      ),
    );
  }
}

class _HomeProblem extends StatelessWidget {
  const _HomeProblem({required this.failure, required this.onRetry});

  final AppFailure failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return switch (failure) {
      AppFailure.networkUnavailable || AppFailure.timeout => MessageView(
        icon: AppIcons.offline,
        title: strings.offlineTitle,
        message: strings.offlineBody,
        actionLabel: strings.tryAgain,
        onAction: onRetry,
      ),
      // The account may not use Discovery; trying again cannot help.
      AppFailure.forbidden => MessageView(
        icon: AppIcons.person,
        title: strings.discoveryClosedTitle,
        message: strings.discoveryClosedBody,
      ),
      _ => MessageView(
        icon: AppIcons.problem,
        title: strings.homeFailedTitle,
        message: strings.homeFailedBody,
        actionLabel: strings.tryAgain,
        onAction: onRetry,
      ),
    };
  }
}
