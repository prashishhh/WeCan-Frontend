import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';

/// The name, icon and empty message of each row of the home page.
extension HomeSectionText on HomeSection {
  AppIcons get icon => switch (this) {
    HomeSection.people => AppIcons.people,
    HomeSection.activities => AppIcons.activities,
    HomeSection.events => AppIcons.events,
    HomeSection.communities => AppIcons.communities,
    HomeSection.places => AppIcons.places,
    HomeSection.opportunities => AppIcons.opportunities,
  };

  String title(AppLocalizations strings) => switch (this) {
    HomeSection.people => strings.sectionPeople,
    HomeSection.activities => strings.sectionActivities,
    HomeSection.events => strings.sectionEvents,
    HomeSection.communities => strings.sectionCommunities,
    HomeSection.places => strings.sectionPlaces,
    HomeSection.opportunities => strings.sectionOpportunities,
  };

  String empty(AppLocalizations strings) => switch (this) {
    HomeSection.people => strings.peopleEmpty,
    HomeSection.activities => strings.activitiesEmpty,
    HomeSection.events => strings.eventsEmpty,
    HomeSection.communities => strings.communitiesEmpty,
    HomeSection.places => strings.placesEmpty,
    HomeSection.opportunities => strings.opportunitiesEmpty,
  };
}
