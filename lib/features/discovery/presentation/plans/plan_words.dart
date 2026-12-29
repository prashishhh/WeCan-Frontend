import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/plan_repository.dart';

/// How the person stands with [plan], in a word or two.
String planStanding(OwnPlan plan, PlanPeriod period, AppLocalizations strings) {
  final isPast = period == PlanPeriod.past;
  return strings.plansStanding(switch (plan.status) {
    PlanStatus.cancelled => 'cancelled',
    PlanStatus.draft => 'draft',
    PlanStatus.waitingForCheck => 'checked',
    PlanStatus.published || PlanStatus.completed => switch (plan.role) {
      PlanRole.host || PlanRole.organizer => isPast ? 'hosted' : 'hosting',
      PlanRole.accepted || PlanRole.registered => isPast ? 'joined' : 'going',
      PlanRole.pending => 'requested',
      PlanRole.invited => 'invited',
    },
  });
}

/// Who hosts [plan] and how many are in, or who sees it before that. Null
/// when there is nothing to add.
String? planDetail(OwnPlan plan, AppLocalizations strings) {
  switch (plan.status) {
    case PlanStatus.draft:
      return strings.plansOnlyYou;
    case PlanStatus.waitingForCheck:
      return strings.plansByTeam;
    case PlanStatus.cancelled:
      return null;
    case PlanStatus.published || PlanStatus.completed:
      final hostName = plan.role.isOwn ? null : plan.hostName;
      final numbers = _numbers(plan, strings);
      final parts = [
        if (hostName != null) strings.plansWith(hostName),
        ?numbers,
      ];
      return parts.isEmpty ? null : parts.join(' · ');
  }
}

/// The line below the next plan, such as "Going, with Asha. 5 of 6 going".
String nextPlanLine(OwnPlan plan, AppLocalizations strings) {
  final standing = planStanding(plan, PlanPeriod.current, strings);
  final hostName = plan.role.isOwn ? null : plan.hostName;
  final line = hostName == null
      ? standing
      : strings.plansNextWith(standing, hostName);
  final numbers = _numbers(plan, strings);
  return numbers == null ? line : strings.plansNextLine(line, numbers);
}

String? _numbers(OwnPlan plan, AppLocalizations strings) {
  final (going, capacity) = (plan.going, plan.capacity);
  if (going == null || capacity == null) return null;
  return switch (plan.type) {
    PlanType.activity => strings.plansGoing(going, capacity),
    PlanType.event => strings.plansRegistered(going, capacity),
  };
}
