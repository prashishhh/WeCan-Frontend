import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/plan_days.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';

/// What a list is narrowed to. One at a time, so what is on screen always
/// follows from the one word that is marked.
final class ListFilter {
  const ListFilter.days(this.days) : category = null, isOwn = false;

  const ListFilter.category(String this.category)
    : days = PlanDays.any,
      isOwn = false;

  const ListFilter.own() : days = PlanDays.any, category = null, isOwn = true;

  static const none = ListFilter.days(PlanDays.any);

  final PlanDays days;

  /// The code of a category.
  final String? category;

  /// Only what is the person's own.
  final bool isOwn;

  @override
  bool operator ==(Object other) =>
      other is ListFilter &&
      other.days == days &&
      other.category == category &&
      other.isOwn == isOwn;

  @override
  int get hashCode => Object.hash(days, category, isOwn);
}

/// The filter of each list. It is forgotten when the list closes.
final listFilterProvider = NotifierProvider.autoDispose
    .family<ChosenFilter, ListFilter, ItemType>((_) => ChosenFilter());

class ChosenFilter extends Notifier<ListFilter> {
  @override
  ListFilter build() => ListFilter.none;

  void choose(ListFilter filter) => state = filter;
}

/// The categories a list can be narrowed to. Empty for plans, which are
/// narrowed by day.
final listCategoriesProvider = FutureProvider.autoDispose
    .family<List<Choice>, ItemType>(
      (ref, type) => ref.watch(listRepositoryProvider).categories(type),
      retry: (_, _) => null,
    );
