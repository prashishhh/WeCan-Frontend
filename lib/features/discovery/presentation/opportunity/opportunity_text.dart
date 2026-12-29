import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/core/time/nepal_time.dart';
import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/opportunity_parts.dart';
import 'package:we_can/features/discovery/domain/plan_link.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';

/// One line under the text of an opportunity, such as where it is.
typedef LetterFact = ({String label, String value});

/// Where people meet: "Bharatpur", "Online" or "Bharatpur or online".
String opportunityWhere(
  WorkArrangement arrangement,
  Area? area,
  AppLocalizations strings,
) => switch (arrangement) {
  WorkArrangement.inPerson => area?.name ?? strings.opportunityAnywhere,
  WorkArrangement.both when area != null => strings.opportunityWhereBoth(
    area.name,
  ),
  WorkArrangement.both || WorkArrangement.remote => strings.opportunityOnline,
};

/// The lines under the text of an opportunity. [closes] says when it closes,
/// and [isOver] whether it did.
List<LetterFact> opportunityFacts({
  required WorkArrangement arrangement,
  required Area? area,
  required List<Choice> skills,
  required PlanLink? community,
  required String? closes,
  required AppLocalizations strings,
  bool isOver = false,
}) => [
  (
    label: strings.opportunityWhere,
    value: opportunityWhere(arrangement, area, strings),
  ),
  if (skills.isNotEmpty)
    (
      label: strings.opportunitySkills,
      value: skills.map((one) => one.name).join(', '),
    ),
  if (community != null)
    (label: strings.opportunityCommunity, value: community.name),
  if (closes != null)
    (
      label: isOver
          ? strings.opportunityClosedLabel
          : strings.opportunityClosesLabel,
      value: closes,
    ),
];

/// When something can be done again, within a sentence: "tomorrow, 9:20 AM".
String opportunityWhen(DateTime moment, DiscoveryText text) =>
    text.strings.chatUntil(
      switch (NepalTime.dayOf(moment).difference(text.today).inDays) {
        0 => 'today',
        1 => 'tomorrow',
        _ => 'other',
      },
      text.date(moment),
      text.time(moment),
    );
