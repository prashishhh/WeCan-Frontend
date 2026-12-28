import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/features/discovery/domain/now_people.dart';
import 'package:we_can/features/discovery/domain/now_report_target.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/now/free_people_controller.dart';
import 'package:we_can/features/discovery/presentation/now/now_safety.dart';
import 'package:we_can/features/discovery/presentation/now/now_words.dart';
import 'package:we_can/features/discovery/presentation/now/widgets/now_heading.dart';
import 'package:we_can/features/discovery/presentation/now/widgets/now_layout.dart';
import 'package:we_can/features/discovery/presentation/now/widgets/now_person_ring.dart';

/// Somebody who is free right now, and a button to ask them to meet. The
/// backend has no answer for a single session, so the page shows what the
/// list knew.
class FreePersonPage extends ConsumerStatefulWidget {
  const FreePersonPage({
    required this.person,
    required this.onClose,
    required this.onFinishProfile,
    required this.onSessionEnded,
    super.key,
  });

  final FreePerson person;
  final VoidCallback onClose;
  final VoidCallback onFinishProfile;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<FreePersonPage> createState() => _FreePersonPageState();
}

class _FreePersonPageState extends ConsumerState<FreePersonPage>
    with ActionRunner, NowSafety {
  late bool _isInvited = widget.person.isInvited;

  static const _tick = 18.0;

  FreePeopleController get _controller =>
      ref.read(freePeopleControllerProvider.notifier);

  @override
  void close() => widget.onClose();

  @override
  void endSession() => widget.onSessionEnded();

  @override
  void finishProfile() => widget.onFinishProfile();

  @override
  Future<void> reload() async {
    final isThere = await _controller.refresh();
    if (!isThere || !mounted) return;
    final people = ref.read(freePeopleControllerProvider).value?.items;
    final id = widget.person.sessionId;
    if (people?.any((one) => one.sessionId == id && one.isInvited) ?? false) {
      setState(() => _isInvited = true);
    }
  }

  Future<void> _invite() async {
    final sent = await run(() async {
      try {
        await _controller.invite(widget.person);
      } on AppException catch (error) {
        // Another phone was faster. It is what the person wanted.
        if (error.code != 'already_invited') rethrow;
        _controller.markInvited(widget.person.sessionId);
      }
    });
    if (!sent || !mounted) return;
    unawaited(AppHaptics.success());
    setState(() => _isInvited = true);
  }

  @override
  Widget build(BuildContext context) {
    // Keeps the list alive, so an invitation shows there as well.
    ref.watch(freePeopleControllerProvider.select((_) => null));
    final person = widget.person;
    final strings = AppLocalizations.of(context);
    final now = ref.watch(currentTimeProvider);
    final text = DiscoveryText(context, today: ref.watch(todayProvider));
    final isOpen = person.isOpenAt(now);
    return NowLayout(
      onClose: widget.onClose,
      onMore: () => openSafetyMenu(
        name: person.name,
        userId: person.userId,
        target: NowReportTarget(NowReportKind.session, person.sessionId),
      ),
      actions: [
        WeCanButton(
          label: !isOpen
              ? strings.nowOver
              : _isInvited
              ? strings.nowInviteSent
              : strings.nowInviteName(person.name),
          kind: isOpen && !_isInvited
              ? WeCanButtonKind.onFeature
              : WeCanButtonKind.onFeatureQuiet,
          icon: isOpen && _isInvited
              ? const AppIcon(AppIcons.check, size: _tick)
              : null,
          loading: isBusy,
          onPressed: isOpen && !_isInvited ? _invite : null,
        ),
      ],
      children: [
        NowPersonRing(photo: person.photo, fraction: person.ringAt(now)),
        NowHeading(
          title: isOpen ? strings.nowPersonFree(person.name) : person.name,
          detail: isOpen
              ? freePersonLine(person, now, text)
              : person.category?.name,
          lines: [
            if (person.note.isNotEmpty) person.note,
            if (person.area case final area?) strings.nowIn(area.name),
          ],
        ),
      ],
    );
  }
}
