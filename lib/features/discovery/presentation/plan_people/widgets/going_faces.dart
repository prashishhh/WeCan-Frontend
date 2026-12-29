import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/features/discovery/domain/plan_people.dart';
import 'package:we_can/features/discovery/presentation/plan/widgets/member_faces.dart';
import 'package:we_can/features/discovery/presentation/plan_people/plan_people_controllers.dart';

/// The faces of everybody who is in an activity. They keep their room while
/// they load, so that nothing jumps.
class GoingFaces extends ConsumerWidget {
  const GoingFaces({required this.activityId, super.key});

  final String activityId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final members = ref.watch(
      planMembersProvider((
        activityId: activityId,
        status: MemberStatus.accepted,
      )),
    );
    return MemberFaces(
      people: [
        for (final member in members.value?.items ?? const <PlanMember>[])
          (name: member.person.name, photo: member.person.photo?.small),
      ],
    );
  }
}
