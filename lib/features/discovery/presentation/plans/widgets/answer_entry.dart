import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/widgets/buttons/pill_button.dart';
import 'package:we_can/design_system/widgets/media/avatar.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/widgets/words_entry.dart';

/// An activity that waits for the person: an invitation to answer, or
/// people who want to join what they host.
class AnswerEntry extends StatelessWidget {
  const AnswerEntry({
    required this.plan,
    required this.text,
    required this.onTap,
    required this.onAccept,
    required this.onRefuse,
    required this.onSeeRequests,
    super.key,
  });

  final OwnPlan plan;
  final DiscoveryText text;
  final VoidCallback onTap;

  /// The answers to an invitation. Null while one is on its way.
  final VoidCallback? onAccept;
  final VoidCallback? onRefuse;

  /// Opens the people who want to join.
  final VoidCallback onSeeRequests;

  static const _face = 88.0;

  /// Keeps a day and its time on one line.
  static String _whole(String time) => time.replaceAll(' ', '\u00A0');

  @override
  Widget build(BuildContext context) {
    final strings = text.strings;
    final isInvited = plan.role == PlanRole.invited;
    final hostName = plan.hostName;
    return WordsEntry(
      headline: !isInvited
          ? strings.plansWantToJoin(plan.waiting)
          : hostName == null
          ? strings.plansInvited
          : strings.plansInvitesYou(hostName),
      name: plan.title,
      detail: _whole(text.dayAndTime(plan.startsAt)),
      face: isInvited
          ? Avatar(photo: plan.hostPhoto?.small, size: _face)
          : null,
      onTap: onTap,
      actions: isInvited
          ? [
              PillButton(
                label: strings.plansAccept,
                semanticLabel: '${strings.plansAccept}, ${plan.title}',
                onTap: onAccept,
              ),
              PillButton(
                label: strings.plansNoThanks,
                semanticLabel: '${strings.plansNoThanks}, ${plan.title}',
                kind: PillKind.quiet,
                onTap: onRefuse,
              ),
            ]
          : [
              PillButton(
                label: strings.plansSeeRequests,
                semanticLabel: '${strings.plansSeeRequests}, ${plan.title}',
                onTap: onSeeRequests,
              ),
            ],
    );
  }
}
