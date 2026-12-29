import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/widgets/layout/page_bar.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/plan/widgets/plan_pending.dart';
import 'package:we_can/features/discovery/presentation/plan_people/invite_people.dart';
import 'package:we_can/features/discovery/presentation/plan_people/widgets/going_faces.dart';

/// Invites connections to the person's own activity.
class InvitePage extends ConsumerWidget {
  const InvitePage({
    required this.plan,
    required this.onOpen,
    required this.onBack,
    required this.onSessionEnded,
    super.key,
  });

  final ItemRef plan;
  final ValueChanged<HomeDestination> onOpen;
  final VoidCallback onBack;
  final VoidCallback onSessionEnded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = ref.watchPlan<ActivityDetails>(plan)?.item;
    if (item == null) {
      return PlanPending(
        plan: plan,
        onBack: onBack,
        onSessionEnded: onSessionEnded,
      );
    }
    final strings = AppLocalizations.of(context);
    return InvitePeople(
      plan: plan,
      bar: PageBar(title: item.title, onBack: onBack, onPanel: true),
      headline: strings.peopleSeatsLeft(item.seatsLeft),
      line: strings.inviteTitle,
      faces: GoingFaces(activityId: plan.id),
      onOpen: onOpen,
      onSessionEnded: onSessionEnded,
    );
  }
}
