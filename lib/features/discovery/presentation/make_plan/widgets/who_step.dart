import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/time/nepal_time.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/inputs/number_stepper.dart';
import 'package:we_can/design_system/widgets/inputs/time_sheet.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/plan_form.dart';
import 'package:we_can/features/discovery/domain/plan_link.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/make_plan/make_plan_words.dart';
import 'package:we_can/features/discovery/presentation/make_plan/widgets/plan_choices.dart';
import 'package:we_can/features/discovery/presentation/make_plan/widgets/plan_notice.dart';
import 'package:we_can/features/discovery/presentation/questions/note_field.dart';
import 'package:we_can/features/discovery/presentation/questions/question_title.dart';

/// The last question of a plan: how many people, who sees it, and how they
/// get in.
class WhoStep extends StatelessWidget {
  const WhoStep({
    required this.form,
    required this.cost,
    required this.communities,
    required this.now,
    required this.refusal,
    required this.text,
    required this.onChanged,
    super.key,
  });

  final PlanForm form;
  final TextEditingController cost;

  /// Those the person is in. Without any, communities are not mentioned.
  final List<PlanLink> communities;
  final DateTime now;
  final PlanRefusal? refusal;
  final DiscoveryText text;
  final ValueChanged<PlanForm> onChanged;

  /// How far one tap goes: events are counted in tens.
  static const _eventStep = 10;

  void _visibility(PlanVisibility visibility) => onChanged(
    form.copyWith(
      visibility: visibility,
      community: switch (visibility) {
        // Only invited people see it, so it stands on no community's page.
        PlanVisibility.invited => (value: null),
        PlanVisibility.community when communities.length == 1 => (
          value: communities.single,
        ),
        _ => null,
      },
    ),
  );

  Future<void> _closingTime(BuildContext context) async {
    final time = await showTimeSheet(
      context,
      title: text.strings.makePlanRegister,
      doneLabel: text.strings.makePlanDone,
      initial: NepalTime.of(form.registrationEndsAt ?? form.startsAt),
      firstDay: text.today,
      lastDay: NepalTime.dayOf(form.startsAt),
    );
    if (time == null) return;
    onChanged(
      form.copyWith(
        registrationEndsAt: (
          value: NepalTime.at(
            time.year,
            time.month,
            time.day,
            time.hour,
            time.minute,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = text.strings;
    final refusal = this.refusal;
    final isActivity = form.type == PlanType.activity;
    final closesAt = form.registrationEndsAt;
    final isHidden = form.visibility == PlanVisibility.invited;
    final isForMembers = form.visibility == PlanVisibility.community;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageInset(
          child: NumberStepper(
            value: form.capacity,
            min: form.limits.fewest,
            max: form.limits.most,
            step: isActivity ? 1 : _eventStep,
            label: strings.makePlanHowMany,
            caption: isActivity
                ? strings.makePlanPeople
                : strings.makePlanSeats,
            fewerLabel: strings.makePlanFewer,
            moreLabel: strings.makePlanMore,
            onChanged: (capacity) =>
                onChanged(form.copyWith(capacity: capacity)),
          ),
        ),
        if (isActivity)
          PlanChoices<JoiningRule>(
            question: strings.makePlanJoining,
            options: [
              (JoiningRule.open, strings.makePlanJoinOpen),
              (JoiningRule.approval, strings.makePlanJoinApproval),
            ],
            chosen: form.joining,
            onTap: (joining) => onChanged(form.copyWith(joining: joining)),
          ),
        PlanChoices<PlanVisibility>(
          question: strings.makePlanVisibility,
          options: [
            (PlanVisibility.everyone, strings.makePlanSeeEveryone),
            if (isActivity)
              (PlanVisibility.invited, strings.makePlanSeeInvited),
            if (communities.isNotEmpty || isForMembers)
              (PlanVisibility.community, strings.makePlanSeeCommunity),
          ],
          chosen: form.visibility,
          onTap: _visibility,
        ),
        if (!isHidden && communities.isNotEmpty)
          PlanChoices<String?>(
            question: isForMembers
                ? strings.makePlanWhichCommunity
                : strings.makePlanInCommunity,
            hint: isForMembers ? null : strings.nowOptional,
            options: [
              if (!isForMembers) (null, strings.makePlanNoCommunity),
              for (final one in communities) (one.id, one.name),
            ],
            chosen: form.community?.id,
            onTap: (id) => onChanged(
              form.copyWith(
                community: (
                  value: communities.where((one) => one.id == id).firstOrNull,
                ),
              ),
            ),
          ),
        if (isActivity) ...[
          QuestionTitle(strings.makePlanCost, hint: strings.nowOptional),
          PageInset(
            child: NoteField(
              controller: cost,
              enabled: true,
              error: refusal?.field == 'costNote' ? refusal?.message : null,
              onChanged: () => onChanged(form.copyWith(costNote: cost.text)),
              hint: strings.makePlanCostHint,
              help: strings.makePlanCostHelp,
              limit: PlanLimits.costNote,
            ),
          ),
        ] else ...[
          PlanChoices<bool>(
            question: strings.makePlanRegister,
            hint: strings.nowOptional,
            options: [
              (true, strings.makePlanRegisterStart),
              (
                false,
                closesAt == null
                    ? strings.makePlanRegisterOther
                    : text.dayAndTime(closesAt),
              ),
            ],
            chosen: closesAt == null,
            onTap: (untilStart) => untilStart
                ? onChanged(form.copyWith(registrationEndsAt: (value: null)))
                : _closingTime(context),
          ),
          if (form.timeProblem(now) == PlanTimeProblem.registrationEnds)
            PlanNotice(
              strings.makePlanTimeProblem(
                PlanTimeProblem.registrationEnds.name,
              ),
            ),
        ],
        if (refusal != null && refusal.field != 'costNote')
          PlanNotice(refusal.message),
        const SizedBox(height: AppSpacing.medium),
      ],
    );
  }
}
