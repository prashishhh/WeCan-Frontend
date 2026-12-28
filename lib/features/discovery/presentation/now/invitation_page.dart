import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/features/discovery/domain/now_people.dart';
import 'package:we_can/features/discovery/domain/now_report_target.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/now/invitations_controller.dart';
import 'package:we_can/features/discovery/presentation/now/now_safety.dart';
import 'package:we_can/features/discovery/presentation/now/widgets/now_heading.dart';
import 'package:we_can/features/discovery/presentation/now/widgets/now_layout.dart';
import 'package:we_can/features/discovery/presentation/now/widgets/now_person_ring.dart';

/// Somebody who asks to meet, and the answer to them. After a yes, the page
/// says how to go on.
class InvitationPage extends ConsumerStatefulWidget {
  const InvitationPage({
    required this.invitation,
    required this.onClose,
    required this.onOpenChat,
    required this.onFinishProfile,
    required this.onSessionEnded,
    super.key,
  });

  final NowInvitation invitation;
  final VoidCallback onClose;
  final VoidCallback onOpenChat;
  final VoidCallback onFinishProfile;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<InvitationPage> createState() => _InvitationPageState();
}

class _InvitationPageState extends ConsumerState<InvitationPage>
    with ActionRunner, NowSafety {
  var _isAccepted = false;

  InvitationsController get _controller =>
      ref.read(invitationsControllerProvider.notifier);

  @override
  void close() => widget.onClose();

  @override
  void endSession() => widget.onSessionEnded();

  @override
  void finishProfile() => widget.onFinishProfile();

  @override
  Future<void> reload() => _controller.refresh();

  Future<void> _accept() async {
    final met = await run(() => _controller.accept(widget.invitation.id));
    if (!met || !mounted) return;
    unawaited(AppHaptics.success());
    setState(() => _isAccepted = true);
  }

  Future<void> _decline() async {
    final declined = await run(() => _controller.decline(widget.invitation.id));
    if (!declined || !mounted) return;
    say(AppLocalizations.of(context).nowDeclined);
    widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    // Keeps the list alive, so an answer shows there as well.
    ref.watch(invitationsControllerProvider.select((_) => null));
    final invitation = widget.invitation;
    final strings = AppLocalizations.of(context);
    final now = ref.watch(currentTimeProvider);
    final text = DiscoveryText(context, today: ref.watch(todayProvider));
    final isOpen = invitation.isOpenAt(now);
    return NowLayout(
      onClose: widget.onClose,
      onMore: () => openSafetyMenu(
        name: invitation.name,
        userId: invitation.userId,
        target: NowReportTarget(NowReportKind.invitation, invitation.id),
      ),
      actions: _isAccepted
          ? [
              WeCanButton(
                label: strings.nowOpenChat,
                kind: WeCanButtonKind.onFeature,
                onPressed: widget.onOpenChat,
              ),
            ]
          : isOpen
          ? [
              WeCanButton(
                label: strings.nowAccept(invitation.name),
                kind: WeCanButtonKind.onFeature,
                loading: isBusy,
                onPressed: _accept,
              ),
              WeCanButton(
                label: strings.nowDecline,
                kind: WeCanButtonKind.onFeatureQuiet,
                onPressed: isBusy ? null : _decline,
              ),
            ]
          : [
              WeCanButton(
                label: strings.nowInvitationOver,
                kind: WeCanButtonKind.onFeatureQuiet,
                onPressed: null,
              ),
            ],
      children: [
        NowPersonRing(
          photo: invitation.photo,
          fraction: invitation.ringAt(now),
        ),
        if (_isAccepted)
          NowHeading(
            title: strings.nowMeeting(invitation.name),
            lines: [strings.nowMeetingBody],
          )
        else
          NowHeading(
            title: strings.nowWantsToMeet(invitation.name),
            detail: isOpen ? text.timeLeft(invitation.leftAt(now)) : null,
            lines: [
              if (invitation.note.isNotEmpty) invitation.note,
              if (isOpen) strings.nowDeclineHint,
            ],
          ),
      ],
    );
  }
}
