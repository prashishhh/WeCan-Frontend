import 'package:we_can/features/discovery/domain/opportunity_form.dart';
import 'package:we_can/features/discovery/domain/opportunity_parts.dart';

/// Somebody who applied for the person's own opportunity in the demo.
final class DemoApplicant {
  DemoApplicant({
    required this.introduction,
    required this.appliedAt,
    this.status = ApplicationStatus.pending,
  });

  final String introduction;
  final DateTime appliedAt;
  ApplicationStatus status;
}

/// An opportunity the person made in the demo.
final class DemoOpportunity {
  DemoOpportunity(
    this.form, {
    this.status = OpportunityStatus.draft,
    this.publishedAt,
    this.closedAt,
    this.refusal,
    Map<String, DemoApplicant>? applicants,
  }) : applicants = applicants ?? {};

  /// What others see.
  OpportunityForm form;
  OpportunityStatus status;
  DateTime? publishedAt;
  DateTime? closedAt;
  String? refusal;

  /// New words that the team is looking at.
  OpportunityForm? change;

  /// By the id of the person.
  final Map<String, DemoApplicant> applicants;

  DateTime? get closesAt =>
      closedAt ??
      form.deadline ??
      publishedAt?.add(const Duration(days: OpportunityLimits.daysOpen));
}

/// What the person applied for in the demo.
final class DemoApplication {
  DemoApplication({this.status = ApplicationStatus.pending});

  ApplicationStatus status;

  /// How often the person applied.
  int tries = 1;
}
