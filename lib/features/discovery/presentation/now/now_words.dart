import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/now_choices.dart';
import 'package:we_can/features/discovery/domain/now_people.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';

/// One of [NowChoices.lengths] in words, such as "1½ hours".
String nowLengthText(int minutes, AppLocalizations strings) =>
    strings.nowLength(switch (minutes) {
      30 => 'half',
      60 => 'one',
      90 => 'oneAndHalf',
      _ => 'two',
    });

/// Who sees the session, in one sentence.
String nowAudienceText(
  NowAudience audience,
  Area? area,
  AppLocalizations strings,
) => switch (audience) {
  NowAudience.connections => strings.nowSeenByConnections,
  NowAudience.nearby when area != null => strings.nowSeenNearby(area.name),
  NowAudience.nearby => strings.nowSeenNearbyAnywhere,
};

/// "Coffee and tea · 1 hr 35 min left", or only the time.
String freePersonLine(FreePerson person, DateTime now, DiscoveryText text) {
  final left = text.timeLeft(person.leftAt(now));
  final category = person.category;
  return category == null
      ? left
      : text.strings.itemSubtitle(category.name, left);
}
