import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/report_reason.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/safety/safety_sheets.dart';

/// Report and block for somebody on a page that is not their profile.
mixin PersonSafety<T extends ConsumerStatefulWidget> on ActionRunner<T> {
  /// Takes [userId] off the page, and lets lists with them load again.
  void afterBlock(String userId);

  /// Asks for the reason and hands it to [send].
  Future<void> reportPerson(
    Future<void> Function(ReportReason reason) send,
  ) async {
    final reason = await chooseReportReason(context, type: ItemType.person);
    if (reason == null || !mounted) return;
    final sent = await run(() => send(reason));
    if (sent && mounted) say(AppLocalizations.of(context).reportSent);
  }

  Future<void> blockPerson(String name, String userId) async {
    final sure = await confirmBlock(context, name: name);
    if (!sure || !mounted) return;
    final blocked = await run(
      () => ref.read(safetyRepositoryProvider).block(userId),
    );
    if (!blocked || !mounted) return;
    say(AppLocalizations.of(context).blocked);
    afterBlock(userId);
  }

  /// Both, about the profile of [userId].
  Future<void> openPersonMenu(String name, String userId) async {
    final choice = await showSafetyMenu(
      context,
      title: name,
      type: ItemType.person,
    );
    if (!mounted) return;
    switch (choice) {
      case SafetyChoice.report:
        final person = ItemRef(ItemType.person, userId);
        await reportPerson(
          (reason) => ref.read(safetyRepositoryProvider).report(person, reason),
        );
      case SafetyChoice.block:
        await blockPerson(name, userId);
      case null:
        break;
    }
  }
}
