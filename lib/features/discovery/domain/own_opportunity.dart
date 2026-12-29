import 'package:we_can/features/discovery/domain/opportunity_parts.dart';

/// Something that stands under "Yours" in Opportunities.
sealed class OwnOpportunityEntry {
  const OwnOpportunityEntry({required this.title});

  final String title;
}

/// An opportunity the person published, or is still writing.
final class OwnOpportunity extends OwnOpportunityEntry {
  const OwnOpportunity({
    required this.id,
    required super.title,
    required this.status,
    this.closesAt,
    this.waiting = 0,
  });

  final String id;
  final OpportunityStatus status;

  /// Null until it was published, unless the person chose a last day.
  final DateTime? closesAt;

  /// How many people wait for the person's answer.
  final int waiting;
}

/// Something the person applied for.
final class SentApplication extends OwnOpportunityEntry {
  const SentApplication({
    required this.id,
    required super.title,
    required this.status,
    this.opportunityId,
  });

  final String id;
  final ApplicationStatus status;

  /// Null once the opportunity cannot be opened any more. The title is then
  /// the one it had when the person applied.
  final String? opportunityId;
}
