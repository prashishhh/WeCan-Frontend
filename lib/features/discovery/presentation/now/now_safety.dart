import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/now_report_target.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/home/home_controller.dart';
import 'package:we_can/features/discovery/presentation/now/free_people_controller.dart';
import 'package:we_can/features/discovery/presentation/now/met_plans.dart';
import 'package:we_can/features/discovery/presentation/now/now_controller.dart';
import 'package:we_can/features/discovery/presentation/now/requests_controller.dart';
import 'package:we_can/features/discovery/presentation/safety/person_safety.dart';
import 'package:we_can/features/discovery/presentation/safety/safety_sheets.dart';

/// Report and block on a page about somebody in WE CAN NOW. The report is
/// about what they said there, which the backend keeps a copy of.
mixin NowSafety<T extends ConsumerStatefulWidget> on PersonSafety<T> {
  /// Closes the page after a block, because its person is gone.
  void close();

  Future<void> openSafetyMenu({
    required String name,
    required String userId,
    required NowReportTarget target,
  }) async {
    final choice = await showSafetyMenu(
      context,
      title: name,
      type: ItemType.person,
    );
    if (!mounted) return;
    switch (choice) {
      case SafetyChoice.report:
        await reportNow(target);
      case SafetyChoice.block:
        await blockPerson(name, userId);
      case null:
        break;
    }
  }

  Future<void> reportNow(NowReportTarget target) => reportPerson(
    (reason) => ref.read(safetyRepositoryProvider).reportNow(target, reason),
  );

  @override
  void afterBlock(String userId) {
    ref.read(metPlansProvider.notifier).forget(userId);
    ref.read(nowControllerProvider.notifier).forgetMeeting();
    ref
      ..invalidate(homeControllerProvider)
      ..invalidate(nowControllerProvider)
      ..invalidate(freePeopleControllerProvider)
      ..invalidate(requestsProvider);
    close();
  }
}
