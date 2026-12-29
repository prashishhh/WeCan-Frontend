import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/page_message.dart';
import 'package:we_can/design_system/widgets/layout/ask_page.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/presentation/action_failure.dart';
import 'package:we_can/features/discovery/presentation/community/community_controllers.dart';
import 'package:we_can/features/discovery/presentation/community/widgets/community_pending.dart';
import 'package:we_can/features/discovery/presentation/community/widgets/community_picture.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/widgets/entries.dart';
import 'package:we_can/features/discovery/presentation/widgets/face_picture.dart';

/// Every coming activity and event of one community, the soonest first.
class CommunityPlansPage extends ConsumerWidget {
  const CommunityPlansPage({
    required this.communityId,
    required this.onOpen,
    required this.onBack,
    required this.onSessionEnded,
    super.key,
  });

  final String communityId;
  final ValueChanged<HomeDestination> onOpen;
  final VoidCallback onBack;
  final VoidCallback onSessionEnded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final details = ref.watchCommunity(communityId);
    if (details == null) {
      return CommunityPending(
        communityId: communityId,
        onBack: onBack,
        onSessionEnded: onSessionEnded,
      );
    }
    final strings = AppLocalizations.of(context);
    final text = DiscoveryText(context, today: ref.watch(todayProvider));
    final provider = communityPlansProvider(communityId);
    ref.listen(provider, (_, next) {
      if (next.error case AppException(failure: AppFailure.unauthorized)) {
        onSessionEnded();
      }
    });
    final plans = ref.watch(provider);
    final name = details.item.name;
    return AskPage(
      isStep: true,
      onBack: onBack,
      title: strings.communityPlans,
      subtitle: name,
      buttonLabel: details.canWrite ? strings.plansMake : null,
      onDone: details.canWrite
          ? () => onOpen(
              MakePlanDestination(community: (id: communityId, name: name)),
            )
          : null,
      children: switch (plans) {
        AsyncValue(value: final items?) when items.isNotEmpty => [
          for (final item in items)
            Padding(
              key: ValueKey(item.id),
              padding: const EdgeInsets.only(bottom: AppSpacing.large),
              child: PageInset(child: _entry(item, text)),
            ),
        ],
        AsyncValue(hasValue: true) => [
          PageInset(child: _none(context, details)),
        ],
        AsyncValue(isLoading: false, :final error?) => [
          PageInset(
            child: PageMessage(
              title: error is AppException && isAboutConnection(error)
                  ? strings.meetOffline
                  : strings.homeFailedTitle,
              message: error is AppException && isAboutConnection(error)
                  ? strings.communityPlansOffline
                  : strings.homeFailedBody,
              actionLabel: strings.tryAgain,
              onAction: () => ref.invalidate(provider),
            ),
          ),
        ],
        _ => [
          Center(
            child: CircularProgressIndicator(
              semanticsLabel: strings.homeLoading,
            ),
          ),
        ],
      },
    );
  }

  Widget _none(BuildContext context, CommunityDetails details) {
    final strings = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.extraLarge),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.small,
        children: [
          Text(
            strings.communityPlansNone,
            style: AppTypography.title1
                .withWeight(FontWeight.w700)
                .style(Theme.of(context).colorScheme.onSurface),
          ),
          Text(
            details.canWrite
                ? strings.communityPlansNoneBody
                : strings.communityPlansNoneVisitor,
            style: AppTypography.body.style(
              AppPanelColors.of(context).secondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _entry(DiscoveryItem item, DiscoveryText text) {
    final strings = text.strings;
    final (picture, words) = switch (item) {
      Activity(
        :final title,
        :final startsAt,
        :final hostName,
        :final hostPhoto,
        :final seatsLeft,
      ) =>
        (
          FacePicture(photo: hostPhoto?.small, name: hostName) as Widget,
          (
            above: text.dayAndTime(startsAt),
            name: title,
            below: strings.activityHost(
              hostName,
              strings.activitySeats(seatsLeft),
            ),
          ),
        ),
      Event(:final title, :final startsAt, :final cover) => (
        CoverPicture(photo: cover?.small, name: title),
        (
          above: text.dayAndTime(startsAt),
          name: title,
          below: strings.communityPlanEvent,
        ),
      ),
      // A community plans nothing else.
      _ => (const SizedBox.shrink(), (above: null, name: '', below: null)),
    };
    return PictureEntry(
      picture: picture,
      words: words,
      onTap: () => onOpen(ItemDestination(item)),
    );
  }
}
