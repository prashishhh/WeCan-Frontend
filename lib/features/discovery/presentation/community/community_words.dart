import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/features/discovery/domain/community_terms.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';

/// What the rules of a community are called.
extension CommunityWords on CommunityDetails {
  /// Where it is, such as "Bharatpur" or "Everywhere in Nepal".
  String place(AppLocalizations strings) => switch (scope) {
    CommunityScope.local => area?.name ?? '',
    CommunityScope.regional => area?.name ?? strings.communityWholeRegion,
    CommunityScope.global => strings.communityEverywhere,
  };

  /// "Bharatpur, 48 members".
  String placeAndMembers(AppLocalizations strings) {
    final members = strings.communityMembers(item.members);
    final place = this.place(strings);
    return place.isEmpty ? members : strings.communityWhere(place, members);
  }

  /// Who can read it and how people join, in one sentence.
  String terms(AppLocalizations strings) => strings.communityTerms(
    '${visibility.name}${joining == JoiningRule.open ? 'Open' : 'Approval'}',
  );
}
