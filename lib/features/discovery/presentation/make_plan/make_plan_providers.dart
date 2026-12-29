import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/own_entry.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/plan_form.dart';
import 'package:we_can/features/discovery/domain/plan_form_store.dart';
import 'package:we_can/features/discovery/domain/plan_link.dart';
import 'package:we_can/features/discovery/domain/plan_maker.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';

/// How many plans the person can still make. Asked again each time the page
/// opens.
final planAllowancesProvider = FutureProvider.autoDispose<PlanAllowances>(
  (ref) => ref.watch(planMakerProvider).allowances(),
  retry: (_, _) => null,
);

/// The answers of the person's own plan, to change them.
final planAnswersProvider = FutureProvider.autoDispose
    .family<PlanForm, ItemRef>(
      (ref, plan) => ref
          .watch(planMakerProvider)
          .answers(PlanType.of(plan.type)!, plan.id),
      retry: (_, _) => null,
    );

/// Looks after the half-finished plan on the phone.
final keptPlanProvider = Provider<KeptPlan>(
  (ref) => KeptPlan(ref.watch(planFormStoreProvider)),
);

class KeptPlan {
  const KeptPlan(this._store);

  final PlanFormStore? _store;

  /// Forgets it when it is about the draft [id]. That draft was finished
  /// or changed elsewhere, so going on from the phone would undo it.
  Future<void> forget(String id) async {
    if ((await _store?.read())?.savedId == id) await _store?.clear();
  }
}

/// What kinds of plans there are. Communities have the same ones.
final planCategoriesProvider = FutureProvider.autoDispose<List<Choice>>(
  (ref) => ref.watch(listRepositoryProvider).categories(ItemType.community),
  retry: (_, _) => null,
);

/// The communities a plan can be shown in: those the person is in.
final planCommunitiesProvider = FutureProvider.autoDispose<List<PlanLink>>((
  ref,
) async {
  final own = await ref.watch(listRepositoryProvider).own(ItemType.community);
  return [
    for (final entry in own)
      if (entry.standing case OwnStanding.runs || OwnStanding.member)
        (id: entry.ref.id, name: entry.title),
  ];
}, retry: (_, _) => null);

/// Listed places of an area whose name fits what is being typed. It waits
/// for a pause in typing.
final planPlacesProvider = FutureProvider.autoDispose
    .family<List<Place>, ({Area area, String text})>((ref, query) async {
      final text = query.text.trim();
      if (text.isNotEmpty) {
        await Future<void>.delayed(_pause);
        if (!ref.mounted) return const [];
      }
      final page = await ref
          .read(listRepositoryProvider)
          .browse(
            ItemType.place,
            area: query.area,
            text: text.length < _fewestLetters ? null : text,
          );
      return [...page.items.whereType<Place>().take(_places)];
    }, retry: (_, _) => null);

const _pause = Duration(milliseconds: 300);
const _fewestLetters = 2;

/// As many as fit on the page beside the questions.
const _places = 4;
