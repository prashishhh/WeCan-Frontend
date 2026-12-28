import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/widgets/layout/confirm_sheet.dart';
import 'package:we_can/features/discovery/domain/now_people.dart';
import 'package:we_can/features/discovery/domain/now_report_target.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/now/met_plans.dart';
import 'package:we_can/features/discovery/presentation/now/now_controller.dart';
import 'package:we_can/features/discovery/presentation/now/now_safety.dart';
import 'package:we_can/features/discovery/presentation/now/widgets/request_entry.dart';

/// What can be done about a request to meet, the same in the list and on
/// the page of a single one.
mixin RequestActions<T extends ConsumerStatefulWidget>
    on ActionRunner<T>, NowSafety<T> {
  /// Called with the id of the chat of an accepted request.
  void openChat(String conversationId);

  /// Called with the id of the other person.
  void openProfile(String userId);

  Widget requestEntry(NowInvitation request, DateTime now, DiscoveryText text) {
    VoidCallback? unlessBusy(Future<void> Function() action) =>
        isBusy ? null : () => unawaited(action());
    return RequestEntry(
      key: ValueKey(request.id),
      request: request,
      now: now,
      text: text,
      onOpenProfile: () => openProfile(request.person.userId),
      onOpenChat: switch (request.conversationId) {
        final chat? => () => openChat(chat),
        null => null,
      },
      onAccept: unlessBusy(() => _accept(request)),
      onDecline: unlessBusy(() => _decline(request)),
      onCancel: unlessBusy(() => _cancel(request)),
      onMore: () => openSafetyMenu(
        name: request.person.name,
        userId: request.person.userId,
        target: NowReportTarget(NowReportKind.invitation, request.id),
      ),
    );
  }

  Future<void> _accept(NowInvitation request) async {
    final accepted = await run(
      () => ref.read(nowRepositoryProvider).accept(request.id),
    );
    if (!accepted) return;
    unawaited(AppHaptics.success());
    await _showChange();
  }

  Future<void> _decline(NowInvitation request) async {
    final declined = await run(
      () => ref.read(nowRepositoryProvider).decline(request.id),
    );
    if (declined) await _showChange();
  }

  /// An accepted plan is somebody's evening, so that one asks first.
  Future<void> _cancel(NowInvitation request) async {
    if (request.isAccepted) {
      final strings = AppLocalizations.of(context);
      final name = request.person.name;
      final sure = await showConfirmSheet(
        context,
        title: strings.nowCantComeTitle(name),
        message: strings.nowCantComeBody(name),
        confirmLabel: strings.nowCantCome,
        cancelLabel: strings.nowKeepPlan,
      );
      if (!sure || !mounted) return;
    }
    final cancelled = await run(
      () => ref.read(nowRepositoryProvider).cancel(request.id),
    );
    if (!cancelled) return;
    ref.read(metPlansProvider.notifier).forget(request.person.userId);
    await _showChange();
  }

  /// The answer changes the person's own session as well as both lists.
  Future<void> _showChange() =>
      ref.read(nowControllerProvider.notifier).reload();
}
