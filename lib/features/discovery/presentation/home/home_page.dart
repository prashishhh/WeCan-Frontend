import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_theme.dart';
import 'package:we_can/design_system/widgets/feedback/message_view.dart';
import 'package:we_can/design_system/widgets/layout/top_fade.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/features/discovery/presentation/area/area_picker.dart';
import 'package:we_can/features/discovery/presentation/home/home_controller.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/home/widgets/home_content.dart';
import 'package:we_can/features/discovery/presentation/home/widgets/home_skeleton.dart';

/// The first screen after signing in: what is on near the person. Shows an
/// outline while it loads, and what went wrong when it cannot.
///
/// The loaded page scrolls behind the phone's clock and battery, where it
/// fades out, so no bar cuts it off.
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
    return AnnotatedRegion(
      value: AppTheme.systemOverlayOf(context),
      child: ColoredBox(
        color: Theme.of(context).colorScheme.surface,
        child: switch (state) {
          // Another area is another page, so the old one does not linger.
          _ when state.isReloading => _safe(const HomeSkeleton()),
          _ when data != null => TopFade(
            child: RefreshIndicator.adaptive(
              edgeOffset: MediaQuery.paddingOf(context).top,
              onRefresh: () => _refresh(context, ref),
              child: HomeContent(
                data: data,
                scrollController: scrollController,
                onOpen: onOpen,
                onChangeArea: () => _chooseArea(context, ref),
              ),
            ),
          ),
          AsyncError(:final error) when !state.isLoading => _safe(
            _HomeProblem(
              failure: error is AppException
                  ? error.failure
                  : AppFailure.unexpected,
              onRetry: () => ref.invalidate(homeControllerProvider),
            ),
          ),
          _ => _safe(const HomeSkeleton()),
        },
      ),
    );
  }

  static Widget _safe(Widget child) => SafeArea(bottom: false, child: child);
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
