import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/features/discovery/domain/now_people.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/now/free_people_controller.dart';
import 'package:we_can/features/discovery/presentation/now/now_words.dart';
import 'package:we_can/features/discovery/presentation/now/widgets/now_person_row.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_list_page.dart';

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
      list: ref
          .watch(freePeopleControllerProvider)
          .whenData(
            (loaded) => loaded.withItems([
              for (final person in loaded.items)
                if (person.isOpenAt(now)) person,
            ]),
          ),
      itemBuilder: (context, person) => NowPersonRow(
        photo: person.photo?.small,
        title: strings.nowPersonFree(person.name),
        detail: person.isInvited
            ? strings.nowInviteSent
            : freePersonLine(person, now, text),
        onTap: () => onOpen(person),
      ),
      onBack: onBack,
      onRefresh: controller.refresh,
      onLoadMore: controller.loadMore,
      onFinishProfile: onFinishProfile,
    );
  }
}
