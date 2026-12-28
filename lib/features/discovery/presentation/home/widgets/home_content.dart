import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/features/discovery/domain/discovery_home.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/home/home_controller.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/home/widgets/finish_profile_card.dart';
import 'package:we_can/features/discovery/presentation/home/widgets/home_header.dart';
import 'package:we_can/features/discovery/presentation/home/widgets/home_row.dart';
import 'package:we_can/features/discovery/presentation/home/widgets/home_search_button.dart';
import 'package:we_can/features/discovery/presentation/home/widgets/next_plans.dart';
import 'package:we_can/features/discovery/presentation/home/widgets/now_card.dart';
import 'package:we_can/features/discovery/presentation/home/widgets/section_shortcuts.dart';
import 'package:we_can/features/discovery/presentation/widgets/activity_card.dart';
import 'package:we_can/features/discovery/presentation/widgets/community_card.dart';
import 'package:we_can/features/discovery/presentation/widgets/event_card.dart';
import 'package:we_can/features/discovery/presentation/widgets/opportunity_card.dart';
import 'package:we_can/features/discovery/presentation/widgets/person_card.dart';
import 'package:we_can/features/discovery/presentation/widgets/place_card.dart';
import 'package:we_can/features/discovery/presentation/widgets/places_credit.dart';

/// The loaded home page. A feature that is switched off leaves no trace: no
/// row, no shortcut and no card.
class HomeContent extends ConsumerWidget {
  const HomeContent({
    required this.data,
    required this.onOpen,
    required this.onChangeArea,
    this.scrollController,
    super.key,
  });

  final HomeData data;
  final ValueChanged<HomeDestination> onOpen;
  final VoidCallback onChangeArea;
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final home = data.home;
    final text = DiscoveryText(context, today: ref.watch(todayProvider));
    final rows = [
      for (final section in HomeSection.values) ?_row(section, text),
    ];
    final plans = data.plans;
    return CustomScrollView(
      controller: scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        HomeHeader(
          data: data,
          text: text,
          onChangeArea: onChangeArea,
          onOpen: onOpen,
        ),
        SliverList.list(
          children: [
            _inset(
              HomeSearchButton(onTap: () => onOpen(const SearchDestination())),
            ),
            if (home.nowIsOn)
              _inset(
                NowCard(
                  session: home.nowSession,
                  ownPhoto: data.ownPhoto,
                  text: text,
                  onOpen: onOpen,
                ),
              ),
            if (!home.profileIsComplete)
              _inset(
                FinishProfileCard(
                  missing: home.missing,
                  onTap: () => onOpen(const FinishProfileDestination()),
                ),
              ),
            if (rows.isNotEmpty)
              SectionShortcuts(
                sections: [
                  for (final section in HomeSection.values)
                    if (_items(section) != null) section,
                ],
                onSelect: (section) => onOpen(SectionDestination(section)),
              ),
            for (final row in rows)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.medium),
                child: row,
              ),
            // Somebody who cannot join anything yet has no plans to miss.
            if (plans != null && (plans.isNotEmpty || home.profileIsComplete))
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.medium),
                child: NextPlans(
                  plans: plans,
                  suggestion: _suggestion(home),
                  text: text,
                  onOpen: onOpen,
                ),
              ),
            const SizedBox(height: AppSpacing.extraLarge),
          ],
        ),
      ],
    );
  }

  Widget _inset(Widget child) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.screenEdge,
      0,
      AppSpacing.screenEdge,
      AppSpacing.medium,
    ),
    child: child,
  );

  List<DiscoveryItem>? _items(HomeSection section) => switch (section) {
    HomeSection.people => data.home.people,
    HomeSection.activities => data.home.activities,
    HomeSection.events => data.home.events,
    HomeSection.communities => data.home.communities,
    HomeSection.places => data.home.places,
    HomeSection.opportunities => data.home.opportunities,
  };

  Widget? _row(HomeSection section, DiscoveryText text) {
    final items = _items(section);
    if (items == null) return null;
    return HomeRow(
      key: ValueKey(section),
      section: section,
      cardWidth: switch (section) {
        HomeSection.people => PersonCard.width,
        HomeSection.activities => ActivityCard.width,
        HomeSection.events => EventCard.width,
        HomeSection.communities => CommunityCard.width,
        HomeSection.places => PlaceCard.width,
        HomeSection.opportunities => OpportunityCard.width,
      },
      cards: [for (final item in items) _card(item, text)],
      footer: section == HomeSection.places ? const PlacesCredit() : null,
      onSeeAll: () => onOpen(SectionDestination(section)),
      onOtherArea: onChangeArea,
    );
  }

  Widget _card(DiscoveryItem item, DiscoveryText text) {
    void open() => onOpen(ItemDestination(item));
    return switch (item) {
      Person() => PersonCard(person: item, onTap: open),
      Activity() => ActivityCard(activity: item, text: text, onTap: open),
      Event() => EventCard(event: item, text: text, onTap: open),
      Community() => CommunityCard(community: item, onTap: open),
      Place() => PlaceCard(place: item, text: text, onTap: open),
      Opportunity() => OpportunityCard(
        opportunity: item,
        text: text,
        onTap: open,
      ),
    };
  }

  /// The first list with something in it that can become a plan, or places
  /// to meet at while nobody has planned anything.
  static HomeSection? _suggestion(DiscoveryHome home) {
    if (home.activities?.isNotEmpty ?? false) return HomeSection.activities;
    if (home.events?.isNotEmpty ?? false) return HomeSection.events;
    if (home.places?.isNotEmpty ?? false) return HomeSection.places;
    return null;
  }
}
