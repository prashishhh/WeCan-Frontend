import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/widgets/layout/page_bar.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/presentation/community/widgets/community_problem.dart';
import 'package:we_can/features/discovery/presentation/item/item_controller.dart';
import 'package:we_can/features/discovery/presentation/item/widgets/item_problem.dart';

extension OpenedCommunity on WidgetRef {
  /// The details of a community for a page behind its own page. Mostly they
  /// are there at once, because that page lies below. Null until then: a
  /// [CommunityPending] stands in for the page.
  CommunityDetails? watchCommunity(String communityId) => switch (watch(
    itemControllerProvider(ItemRef(ItemType.community, communityId)),
  ).value?.details) {
    final CommunityDetails details => details,
    _ => null,
  };
}

/// Stands in for a page behind the page of a community that was opened by
/// its address, until the community has loaded. Says so when it does not.
class CommunityPending extends ConsumerWidget {
  const CommunityPending({
    required this.communityId,
    required this.onBack,
    required this.onSessionEnded,
    super.key,
  });

  final String communityId;
  final VoidCallback onBack;
  final VoidCallback onSessionEnded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final provider = itemControllerProvider(
      ItemRef(ItemType.community, communityId),
    );
    ref.listen(provider, (_, next) {
      if (next.error case AppException(failure: AppFailure.unauthorized)) {
        onSessionEnded();
      }
    });
    final state = ref.watch(provider);
    if (state.hasError && !state.isLoading) {
      return CommunityProblem(
        error: state.error,
        offline: strings.communityOfflineBody,
        gone: strings.communityGoneBody,
        onRetry: () => ref.invalidate(provider),
        onBack: onBack,
      );
    }
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            PageBar(title: '', onBack: onBack),
            Expanded(
              child: ItemLoading(
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
