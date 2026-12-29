import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/opportunity_parts.dart';
import 'package:we_can/features/discovery/domain/plan_link.dart';

/// What the backend accepts for an opportunity.
abstract final class OpportunityLimits {
  static const title = 80;
  static const description = 2000;
  static const skills = 10;

  /// How far ahead the last day may be.
  static const daysAhead = 180;

  /// How long it stays open without a last day.
  static const daysOpen = 60;

  /// How long the publisher can answer people after it closed.
  static const answerDays = 30;

  /// How many can be made within 24 hours.
  static const aDay = 3;
}

/// What the person has said about an opportunity they are making.
final class OpportunityForm {
  const OpportunityForm({
    this.title = '',
    this.description = '',
    this.category,
    this.arrangement = WorkArrangement.inPerson,
    this.area,
    this.skills = const [],
    this.deadline,
    this.community,
    this.closesAt,
    this.savedId,
    this.status = OpportunityStatus.draft,
    this.wasRefused = false,
    this.wasSent = false,
    this.isChanged = false,
  });

  final String title;
  final String description;
  final Choice? category;
  final WorkArrangement arrangement;

  /// Where to meet. Optional for something that is only online.
  final Area? area;
  final List<Choice> skills;

  /// The end of the last day. Null means [OpportunityLimits.daysOpen] days
  /// from the day others see it.
  final DateTime? deadline;
  final PlanLink? community;

  /// When it closes without a [deadline]. Null while others have not seen
  /// it.
  final DateTime? closesAt;

  /// The id on the backend, once its answer arrived.
  final String? savedId;
  final OpportunityStatus status;

  /// Whether the team sent it back.
  final bool wasRefused;

  /// Whether it was sent before, also when no answer arrived.
  final bool wasSent;

  /// Whether something changed since the backend last saved it.
  final bool isChanged;

  bool get isPublished => status == OpportunityStatus.published;

  bool get isEmpty =>
      category == null && title.trim().isEmpty && description.trim().isEmpty;

  bool get hasWords => title.trim().isNotEmpty && description.trim().isNotEmpty;

  bool get hasWhere => area != null || !arrangement.needsArea;

  bool get isComplete => category != null && hasWords && hasWhere;

  /// Whether the last day, if one was chosen, is still to come at [now].
  bool isOpenAt(DateTime now) => deadline?.isAfter(now) ?? true;

  /// A copy with some answers changed. What can be taken back is wrapped, so
  /// that null can be told from no change.
  OpportunityForm copyWith({
    String? title,
    String? description,
    Choice? category,
    WorkArrangement? arrangement,
    ({Area? value})? area,
    List<Choice>? skills,
    ({DateTime? value})? deadline,
    ({PlanLink? value})? community,
  }) => OpportunityForm(
    title: title ?? this.title,
    description: description ?? this.description,
    category: category ?? this.category,
    arrangement: arrangement ?? this.arrangement,
    area: area == null ? this.area : area.value,
    skills: skills ?? this.skills,
    deadline: deadline == null ? this.deadline : deadline.value,
    community: community == null ? this.community : community.value,
    closesAt: closesAt,
    savedId: savedId,
    status: status,
    wasRefused: wasRefused,
    wasSent: wasSent,
    isChanged: true,
  );

  /// The same answers, just before they are sent.
  OpportunityForm sent() => _mark(savedId: savedId, isChanged: isChanged);

  /// The same answers, once the backend keeps them as [id].
  OpportunityForm saved(String id) => _mark(savedId: id, isChanged: false);

  OpportunityForm _mark({required String? savedId, required bool isChanged}) =>
      OpportunityForm(
        title: title,
        description: description,
        category: category,
        arrangement: arrangement,
        area: area,
        skills: skills,
        deadline: deadline,
        community: community,
        closesAt: closesAt,
        savedId: savedId,
        status: status,
        wasRefused: wasRefused,
        wasSent: true,
        isChanged: isChanged,
      );
}
