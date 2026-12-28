import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/features/discovery/domain/now_people.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/now/free_people_controller.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_list_page.dart';
import 'package:we_can/features/discovery/presentation/widgets/entries.dart';
import 'package:we_can/features/discovery/presentation/widgets/face_picture.dart';

/// Everybody who is free right now and wants this person to know. It says
/// no distance and no number of people.
class FreeNowPage extends ConsumerWidget {
  const FreeNowPage({
    required this.onOpen,
    required this.onBack,
    required this.onFinishProfile,
    required this.onSessionEnded,
    super.key,
  });

  final ValueChanged<FreePerson> onOpen;
  final VoidCallback onBack;
  final VoidCallback onFinishProfile;
  final VoidCallback onSessionEnded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(freePeopleControllerProvider, (_, next) {
      if (next.error case AppException(failure: AppFailure.unauthorized)) {
        onSessionEnded();
      }
    });
    final now = ref.watch(currentTimeProvider);
    final text = DiscoveryText(context, today: ref.watch(todayProvider));
    final strings = AppLocalizations.of(context);
    final controller = ref.read(freePeopleControllerProvider.notifier);
    return PagedListPage(
      title: strings.nowFreeTitle,
      emptyText: strings.nowFreeEmpty,
      // Whoever's time ran out leaves the list without a new request.
      isShown: (person) => person.isOpenAt(now),
      list: ref.watch(freePeopleControllerProvider),
      itemBuilder: (context, person, _) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.large),
        child: PictureEntry(
          picture: FacePicture(photo: person.photo?.small, name: person.name),
          words: (
            above: person.isInvited
                ? strings.nowInviteSent
                : text.timeLeft(person.leftAt(now)),
            name: person.name,
            below: person.category?.name,
          ),
          onTap: () => onOpen(person),
        ),
      ),
      onBack: onBack,
      onRefresh: controller.refresh,
      onLoadMore: controller.loadMore,
      onFinishProfile: onFinishProfile,
    );
  }
}
