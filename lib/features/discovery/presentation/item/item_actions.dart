import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/links/external_link_opener.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/home/home_controller.dart';
import 'package:we_can/features/discovery/presentation/item/item_controller.dart';
import 'package:we_can/features/discovery/presentation/item/item_header.dart';
import 'package:we_can/features/discovery/presentation/lists/item_list_controller.dart';
import 'package:we_can/features/discovery/presentation/safety/safety_sheets.dart';

/// What every page of one thing can do: save it, report it, block the
/// person, and open a link that belongs to it.
mixin ItemActions<T extends ConsumerStatefulWidget> on ActionRunner<T> {
  ItemRef get itemRef;

  void closePage();

  Future<void> toggleSaved() async {
    try {
      await ref.read(itemControllerProvider(itemRef).notifier).toggleSaved();
    } on AppException catch (error) {
      if (mounted) await explain(error);
    }
  }

  /// Opens a link that the team checked: a photo's credit or an online
  /// event.
  Future<void> openCheckedLink(Uri url) async {
    final opened = await ref.read(externalLinkOpenerProvider).openChecked(url);
    if (!opened && mounted) say(AppLocalizations.of(context).linkOpenFailed);
  }

  Future<void> openSafetyMenu(DiscoveryItem item) async {
    final choice = await showSafetyMenu(
      context,
      title: titleOf(item),
      type: itemRef.type,
    );
    if (!mounted) return;
    switch (choice) {
      case SafetyChoice.report:
        await report();
      case SafetyChoice.block:
        await _block(titleOf(item));
      case null:
        break;
    }
  }

  /// Asks for the reason and sends it.
  Future<void> report() async {
    final reason = await chooseReportReason(context, type: itemRef.type);
    if (reason == null || !mounted) return;
    final sent = await run(
      () => ref.read(safetyRepositoryProvider).report(itemRef, reason),
    );
    if (sent && mounted) say(AppLocalizations.of(context).reportSent);
  }

  Future<void> _block(String name) async {
    final sure = await confirmBlock(context, name: name);
    if (!sure || !mounted) return;
    final blocked = await run(
      () => ref.read(safetyRepositoryProvider).block(itemRef.id),
    );
    if (!blocked || !mounted) return;
    ref
      ..invalidate(homeControllerProvider)
      ..invalidate(itemListProvider);
    say(AppLocalizations.of(context).blocked);
    closePage();
  }
}
