import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';
import 'package:we_can/features/discovery/domain/plan_form.dart';
import 'package:we_can/features/discovery/domain/plan_people.dart';

/// A sample plan of the person's own.
final class DemoPlan {
  DemoPlan(
    this.form, {
    this.status = PlanStatus.draft,
    this.refusal,
    this.cover,
    List<EventGuest> guests = const [],
  }) : guests = [...guests];

  /// What others see.
  PlanForm form;
  PlanStatus status;

  /// Answers that wait for the team, while others see [form].
  PlanForm? change;

  /// What the team wrote when it sent the event back.
  String? refusal;
  PhotoLinks? cover;
  NewCover? newCover;

  /// Who registered for the event.
  final List<EventGuest> guests;
}

/// How somebody stands with a sample activity.
typedef DemoMember = ({MemberStatus status, DateTime since});
