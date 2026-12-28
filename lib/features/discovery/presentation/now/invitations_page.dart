import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/features/discovery/domain/now_people.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/now/invitations_controller.dart';
import 'package:we_can/features/discovery/presentation/now/widgets/now_person_row.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_list_page.dart';

/// People who ask to meet during the person's own session.
class InvitationsPage extends ConsumerWidget {
  const InvitationsPage({
    required this.onOpen,
    required this.onBack,
    required this.onFinishProfile,
    required this.onSessionEnded,
    super.key,
  });

  final ValueChanged<NowInvitation> onOpen;
  final VoidCallback onBack;
  final VoidCallback onFinishProfile;
  final VoidCallback onSessionEnded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(invitationsControllerProvider, (_, next) {
      if (next.error case AppException(failure: AppFailure.unauthorized)) {
        onSessionEnded();
      }
    });
    final now = ref.watch(currentTimeProvider);
    final text = DiscoveryText(context, today: ref.watch(todayProvider));
    final strings = AppLocalizations.of(context);
    final controller = ref.read(invitationsControllerProvider.notifier);
    return PagedListPage(
      title: strings.nowInvitationsTitle,
      emptyText: strings.nowInvitationsEmpty,
      // Invitations end together with the session.
      list: ref
          .watch(invitationsControllerProvider)
          .whenData(
            (loaded) => loaded.withItems([
              for (final invitation in loaded.items)
                if (invitation.isOpenAt(now)) invitation,
            ]),
          ),
      itemBuilder: (context, invitation, _) => NowPersonRow(
        photo: invitation.photo?.small,
        title: strings.nowWantsToMeet(invitation.name),
        detail: invitation.note.isEmpty
            ? text.timeLeft(invitation.leftAt(now))
            : invitation.note,
        onTap: () => onOpen(invitation),
      ),
      onBack: onBack,
      onRefresh: controller.refresh,
      onLoadMore: controller.loadMore,
      onFinishProfile: onFinishProfile,
    );
  }
}
