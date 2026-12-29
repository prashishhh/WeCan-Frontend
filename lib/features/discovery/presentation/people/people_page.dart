import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/features/discovery/domain/connection.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/people_view_store.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_items.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_list.dart';
import 'package:we_can/features/discovery/presentation/people/cards/people_cards.dart';
import 'package:we_can/features/discovery/presentation/people/connections/connection_entries.dart';
import 'package:we_can/features/discovery/presentation/people/people_actions.dart';
import 'package:we_can/features/discovery/presentation/people/people_controllers.dart';
import 'package:we_can/features/discovery/presentation/people/widgets/people_header.dart';
import 'package:we_can/features/discovery/presentation/people/widgets/people_problem.dart';
import 'package:we_can/features/discovery/presentation/people/widgets/people_skeleton.dart';
import 'package:we_can/features/discovery/presentation/people/widgets/person_entry.dart';
import 'package:we_can/features/discovery/presentation/safety/person_safety.dart';

/// The People tab: a list or cards of people to meet, and the ones the
/// person is connected with.
///
/// The list always comes first and is never more than one tap away, because
/// nobody has to swipe. The app remembers which of the two was used last.
class PeoplePage extends ConsumerStatefulWidget {
  const PeoplePage({
    required this.onOpen,
    required this.onSessionEnded,
    super.key,
  });

  final ValueChanged<HomeDestination> onOpen;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<PeoplePage> createState() => _PeoplePageState();
}

class _PeoplePageState extends ConsumerState<PeoplePage>
    with ActionRunner, PersonSafety, PeopleActions {
  final _listScroll = ScrollController();
  final _yoursScroll = ScrollController();

  /// Not remembered: whoever opens the tab wants to meet somebody.
  var _showsYours = false;

  @override
  void dispose() {
    _listScroll.dispose();
    _yoursScroll.dispose();
    super.dispose();
  }

  @override
  void open(HomeDestination destination) => widget.onOpen(destination);

  @override
  void endSession() => widget.onSessionEnded();

  @override
  Future<void> reload() async => ref
    ..invalidate(peopleProvider)
    ..invalidate(connectionListProvider);

  void _choose(PeoplePart part) {
    setState(() => _showsYours = part == PeoplePart.yours);
    if (_showsYours) return;
    ref
        .read(peopleViewProvider.notifier)
        .choose(part == PeoplePart.cards ? PeopleView.cards : PeopleView.list);
  }

  void _seeRequests() => open(const PeopleRequestsDestination());

  void _endWhenSignedOut(AsyncValue<Object?>? _, AsyncValue<Object?> next) {
    if (next.error case AppException(failure: AppFailure.unauthorized)) {
      widget.onSessionEnded();
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasCards = ref.watch(hasCardsProvider).value ?? false;
    final view = ref.watch(peopleViewProvider);
    final filters = ref.watch(
      peopleFilterProvider.select((filter) => filter.count),
    );
    final chosen = _showsYours
        ? PeoplePart.yours
        : hasCards && view.value == PeopleView.cards
        ? PeoplePart.cards
        : PeoplePart.list;
    PeopleParts parts({bool onNavy = false}) => PeopleParts(
      parts: [
        PeoplePart.list,
        if (hasCards) PeoplePart.cards,
        PeoplePart.yours,
      ],
      chosen: chosen,
      onChoose: _choose,
      filters: filters,
      onFilter: chosen == PeoplePart.yours
          ? null
          : () => open(const PeopleFilterDestination()),
      onNavy: onNavy,
    );
    final header = PeopleHeader(
      onRequests: _seeRequests,
      onFind: () => open(const FindPersonDestination()),
      parts: parts(),
    );
    if (chosen == PeoplePart.cards) {
      return PeopleCards(
        parts: parts(onNavy: true),
        header: header,
        onOpen: widget.onOpen,
        onGoToList: () => _choose(PeoplePart.list),
        onSessionEnded: widget.onSessionEnded,
      );
    }
    return SafeArea(
      bottom: false,
      child: chosen == PeoplePart.yours
          ? _yours(header)
          : _people(header, isReady: !view.isLoading),
    );
  }

  /// [isReady] is false for the moment in which the phone looks up how
  /// people were shown last. Loading the list would be in vain if it was
  /// as cards.
  Widget _people(Widget header, {required bool isReady}) {
    if (isReady) ref.listen(peopleProvider, _endWhenSignedOut);
    final people = isReady
        ? ref.watch(peopleProvider)
        : const AsyncLoading<PagedItems<Person>>();
    return PagedList<Person>(
      scrollController: _listScroll,
      top: [SliverToBoxAdapter(child: header)],
      list: people,
      shows: PeoplePart.list,
      loading: const PeopleSkeleton(face: PersonEntry.face, rows: 3),
      problem: (error) => _problem(
        error,
        offline: strings.meetOfflinePeople,
        onRetry: () => ref.invalidate(peopleProvider),
      ),
      empty: _nobody(),
      lead:
          people.value?.items.any((one) => one.sharedInterests.isNotEmpty) ??
              false
          ? _heading(strings.meetBothLike)
          : null,
      itemBuilder: (context, person, _) => PersonEntry(
        key: ValueKey(person.id),
        person: person,
        onOpen: () => open(ItemDestination(person)),
        onConnect: () => connect(person.id, person.displayName),
        onChat: () => openChatWith(person.id),
        onMore: () => openMenu(userId: person.id, name: person.displayName),
      ),
      onRefresh: () => ref.read(peopleProvider.notifier).refresh(),
      onLoadMore: ({again = false}) =>
          ref.read(peopleProvider.notifier).loadMore(again: again),
      onFinishProfile: finishProfile,
    );
  }

  Widget _nobody() {
    final filter = ref.watch(peopleFilterProvider);
    final change = ref.read(peopleFilterProvider.notifier);
    if (filter.isEmpty) {
      return PeopleMessage(
        title: strings.meetNobody,
        message: strings.meetNobodyPlain,
        actionLabel: strings.meetSeeRequests,
        onAction: _seeRequests,
      );
    }
    final clear = (label: strings.meetClear, onTap: change.clear);
    return filter.area == null
        ? PeopleMessage(
            title: strings.meetNobody,
            message: strings.meetNobodyNewBody,
            actionLabel: clear.label,
            onAction: clear.onTap,
          )
        : PeopleMessage(
            title: strings.meetNobody,
            message: strings.meetNobodyBody,
            actionLabel: strings.meetAllNepal,
            onAction: () => change.use(filter.copyWith(area: () => null)),
            second: filter.count > 1 ? clear : null,
          );
  }

  Widget _yours(Widget header) {
    ref.listen(connectionListProvider, _endWhenSignedOut);
    final connections = ref.watch(connectionListProvider);
    final today = ref.watch(todayProvider);
    final fresh = [
      for (final one in connections.value?.items ?? const <Connection>[])
        if (isNewConnection(one, today: today)) one,
    ];
    final hasOlder =
        fresh.length < (connections.value?.items.length ?? 0) ||
        connections.value?.nextCursor != null;
    return PagedList<Connection>(
      scrollController: _yoursScroll,
      top: [
        SliverToBoxAdapter(child: header),
        if (fresh.isNotEmpty)
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PageInset(child: _heading(strings.meetNew)),
                NewConnections(
                  connections: fresh,
                  today: today,
                  onChat: (one) => open(ChatDestination(one.conversationId)),
                ),
                const SizedBox(height: AppSpacing.extraLarge),
              ],
            ),
          ),
      ],
      list: connections,
      shows: PeoplePart.yours,
      loading: const PeopleSkeleton(
        face: ConnectionRow.face,
        rows: 5,
        hasFaceFirst: true,
      ),
      problem: (error) => _problem(
        error,
        offline: strings.meetOfflineYours,
        onRetry: () => ref.invalidate(connectionListProvider),
      ),
      empty: fresh.isNotEmpty
          ? null
          : PeopleMessage(
              title: strings.meetNobodyYet,
              message: strings.meetNobodyYetBody,
              actionLabel: strings.meetLookAtPeople,
              onAction: () => _choose(PeoplePart.list),
              second: (label: strings.meetSeeRequests, onTap: _seeRequests),
            ),
      lead: fresh.isNotEmpty && hasOlder
          ? _heading(strings.meetEveryone)
          : null,
      arrange: (all) => [
        for (final one in all)
          if (!fresh.contains(one)) one,
      ],
      itemBuilder: (context, one, _) => ConnectionRow(
        key: ValueKey(one.id),
        connection: one,
        today: today,
        onOpen: one.person.username == null
            ? null
            : () => open(
                RefDestination(ItemRef(ItemType.person, one.person.userId)),
              ),
        onChat: () => open(ChatDestination(one.conversationId)),
        onMore: () => _openConnectionMenu(one),
      ),
      onRefresh: () => ref.read(connectionListProvider.notifier).refresh(),
      onLoadMore: ({again = false}) =>
          ref.read(connectionListProvider.notifier).loadMore(again: again),
      onFinishProfile: finishProfile,
    );
  }

  Future<void> _openConnectionMenu(Connection one) => openMenu(
    userId: one.person.userId,
    name: one.person.name,
    // Whoever hides their profile stays a connection without a page.
    hasProfile: one.person.username != null,
    isConnected: true,
    connectionId: one.id,
  );

  Widget _problem(
    Object? error, {
    required String offline,
    required VoidCallback onRetry,
  }) => PeopleProblem(
    error: error,
    offline: offline,
    onRetry: onRetry,
    onFinishProfile: finishProfile,
    onSeeRequests: _seeRequests,
  );

  Widget _heading(String text) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.medium),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: AppTypography.title3.style(AppPanelColors.of(context).secondary),
      ),
    ),
  );
}
