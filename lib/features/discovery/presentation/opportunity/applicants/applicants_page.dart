import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/widgets/inputs/choice_chips.dart';
import 'package:we_can/design_system/widgets/layout/confirm_sheet.dart';
import 'package:we_can/design_system/widgets/layout/page_bar.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/opportunity_parts.dart';
import 'package:we_can/features/discovery/domain/opportunity_publisher.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/item/item_controller.dart';
import 'package:we_can/features/discovery/presentation/opportunity/applicants/applicant_row.dart';
import 'package:we_can/features/discovery/presentation/opportunity/applicants/applicant_sheet.dart';
import 'package:we_can/features/discovery/presentation/opportunity/applicants/applicants_controller.dart';
import 'package:we_can/features/discovery/presentation/opportunity/opportunity_sheets.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_items.dart';
import 'package:we_can/features/discovery/presentation/plan/widgets/plan_pending.dart';
import 'package:we_can/features/discovery/presentation/plan_people/widgets/people_layout.dart';
import 'package:we_can/features/discovery/presentation/plan_people/widgets/people_message.dart';
import 'package:we_can/features/discovery/presentation/safety/person_safety.dart';

enum _MoreChoice { profile, report, block }

/// The people who applied for the person's own opportunity. A tap opens what
/// somebody wrote, and the answers to it.
class ApplicantsPage extends ConsumerStatefulWidget {
  const ApplicantsPage({
    required this.opportunityId,
    required this.onOpen,
    required this.onBack,
    required this.onSessionEnded,
    super.key,
  });

  final String opportunityId;
  final ValueChanged<HomeDestination> onOpen;
  final VoidCallback onBack;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<ApplicantsPage> createState() => _ApplicantsPageState();
}

class _ApplicantsPageState extends ConsumerState<ApplicantsPage>
    with ActionRunner, PersonSafety {
  var _status = ApplicationStatus.pending;

  String get _id => widget.opportunityId;
  ItemRef get _item => ItemRef(ItemType.opportunity, _id);
  AppLocalizations get _strings => AppLocalizations.of(context);

  ApplicantsQuery _query(ApplicationStatus status) =>
      (opportunityId: _id, status: status);

  @override
  void endSession() => widget.onSessionEnded();

  @override
  void finishProfile() => widget.onOpen(const FinishProfileDestination());

  @override
  Future<void> reload() async {
    ref.invalidate(applicantsProvider);
    await ref.read(itemControllerProvider(_item).notifier).reload();
  }

  @override
  void afterBlock(String userId) => unawaited(reload());

  @override
  Widget build(BuildContext context) {
    final details = ref.watchPlan<OpportunityDetails>(_item);
    return details == null
        ? PlanPending(
            plan: _item,
            onBack: widget.onBack,
            onSessionEnded: widget.onSessionEnded,
          )
        : _people(details);
  }

  Widget _people(OpportunityDetails details) {
    final provider = applicantsProvider(_query(_status));
    ref.listen(provider, (_, next) {
      if (next.error case AppException(failure: AppFailure.unauthorized)) {
        widget.onSessionEnded();
      }
    });
    final list = ref.watch(provider);
    final text = DiscoveryText(context, today: ref.watch(todayProvider));
    final now = ref.watch(currentTimeProvider);
    final isOpen = details.isOpen(now);
    // Without a day the backend decides whether it is too late.
    final canAnswer = isOpen || (details.answersUntil?.isAfter(now) ?? true);
    final isEmpty = list.value?.items.isEmpty ?? false;
    final others =
        isEmpty && _status == ApplicationStatus.pending && _hasAnswered();
    return PeopleLayout<Applicant>(
      bar: PageBar(
        title: details.item.title,
        onBack: widget.onBack,
        onPanel: true,
      ),
      headline: _headline(list.value, hasAnswered: others),
      line: _line(details, text, isOpen: isOpen, canAnswer: canAnswer),
      chips: ChoiceChips<ApplicationStatus>(
        label: _strings.opportunityWhich,
        options: [
          (ApplicationStatus.pending, _strings.opportunityWaitingTab),
          (ApplicationStatus.accepted, _strings.opportunityAcceptedTab),
          (ApplicationStatus.declined, _strings.opportunityDeclinedTab),
        ],
        chosen: _status,
        onTap: (status) => setState(() => _status = status),
      ),
      list: list,
      empty: _empty(hasAnswered: others, isOpen: isOpen),
      itemBuilder: (context, applicant, _) => ApplicantRow(
        key: ValueKey(applicant.applicationId),
        applicant: applicant,
        when: text.since(applicant.appliedAt, now: now),
        onTap: () => _read(applicant, canAnswer: canAnswer),
        onChat: switch (applicant.conversationId) {
          final chat? => () => widget.onOpen(ChatDestination(chat)),
          null => null,
        },
      ),
      onRefresh: _refresh,
      onLoadMore: ({again = false}) =>
          ref.read(provider.notifier).loadMore(again: again),
      onFinishProfile: finishProfile,
    );
  }

  /// Whether somebody was answered already, which tells "nobody yet" from
  /// "nobody any more". Asked only while nobody waits.
  bool _hasAnswered() =>
      [ApplicationStatus.accepted, ApplicationStatus.declined].any(
        (status) =>
            ref
                .watch(applicantsProvider(_query(status)))
                .value
                ?.items
                .isNotEmpty ??
            false,
      );

  String _headline(PagedItems<Applicant>? loaded, {required bool hasAnswered}) {
    // The room stays free until the number is known.
    if (loaded == null) return ' ';
    final count = loaded.items.length;
    final hasMore = loaded.nextCursor != null;
    return switch (_status) {
      ApplicationStatus.accepted when count == 0 =>
        _strings.opportunityNobodyIn,
      ApplicationStatus.accepted when hasMore => _strings.opportunityInMore(
        count,
      ),
      ApplicationStatus.accepted => _strings.opportunityIn(count),
      ApplicationStatus.declined when count == 0 =>
        _strings.opportunityNobodyDeclined,
      ApplicationStatus.declined when hasMore =>
        _strings.opportunityDeclinedMore(count),
      ApplicationStatus.declined => _strings.opportunityDeclined(count),
      _ when count == 0 && hasAnswered => _strings.opportunityNobodyWaits,
      _ when count == 0 => _strings.opportunityNobodyYet,
      _ when hasMore => _strings.opportunityWroteMore(count),
      _ => _strings.opportunityWrote(count),
    };
  }

  String _line(
    OpportunityDetails details,
    DiscoveryText text, {
    required bool isOpen,
    required bool canAnswer,
  }) {
    final closesAt = details.item.closesAt;
    if (isOpen && closesAt != null) {
      return _strings.opportunityOpenUntil(text.date(closesAt));
    }
    final until = details.answersUntil;
    return canAnswer && until != null
        ? _strings.opportunityAnswerUntil(text.date(until))
        : _strings.opportunityClosedTitle;
  }

  Widget _empty({required bool hasAnswered, required bool isOpen}) =>
      switch (_status) {
        ApplicationStatus.accepted => PeopleMessage(
          title: _strings.opportunityNobodyInBody,
        ),
        ApplicationStatus.declined => PeopleMessage(
          title: _strings.opportunityNobodyDeclinedBody,
        ),
        _ when !isOpen => PeopleMessage(title: _strings.opportunityYoursOver),
        _ => PeopleMessage(
          title: hasAnswered
              ? _strings.opportunityNobodyWaitsTitle
              : _strings.opportunityNobodyYetTitle,
          message: _strings.opportunityNobodyYetBody,
        ),
      };

  Future<void> _refresh() async {
    unawaited(ref.read(itemControllerProvider(_item).notifier).reload());
    final worked = await ref
        .read(applicantsProvider(_query(_status)).notifier)
        .refresh();
    if (!worked && mounted) say(_strings.refreshFailed);
  }

  Future<void> _read(Applicant applicant, {required bool canAnswer}) async {
    final choice = await showApplicantSheet(
      context,
      applicant: applicant,
      canAnswer: canAnswer && applicant.status == ApplicationStatus.pending,
    );
    if (!mounted) return;
    switch (choice) {
      case ApplicantChoice.profile:
        _openProfile(applicant);
      case ApplicantChoice.more:
        await _openMore(applicant);
      case ApplicantChoice.accept:
        await _accept(applicant);
      case ApplicantChoice.decline:
        await _decline(applicant);
      case ApplicantChoice.chat:
        widget.onOpen(ChatDestination(applicant.conversationId!));
      case null:
        break;
    }
  }

  void _openProfile(Applicant applicant) => widget.onOpen(
    RefDestination(ItemRef(ItemType.person, applicant.person.userId)),
  );

  Future<void> _openMore(Applicant applicant) async {
    final name = applicant.person.name;
    final choice = await showRowsSheet(
      context,
      title: name,
      rows: [
        if (applicant.person.username != null)
          (
            value: _MoreChoice.profile,
            label: _strings.opportunitySeeProfile,
            isDanger: false,
          ),
        if (applicant.introduction != null)
          (
            value: _MoreChoice.report,
            label: _strings.opportunityReportWords(name),
            isDanger: false,
          ),
        (
          value: _MoreChoice.block,
          label: _strings.opportunityBlock(name),
          isDanger: true,
        ),
      ],
    );
    if (!mounted) return;
    switch (choice) {
      case _MoreChoice.profile:
        _openProfile(applicant);
      case _MoreChoice.report:
        await reportPerson(
          (reason) => ref
              .read(safetyRepositoryProvider)
              .reportApplication(applicant.applicationId, reason),
        );
      case _MoreChoice.block:
        await blockPerson(name, applicant.person.userId);
      case null:
        break;
    }
  }

  Future<void> _accept(Applicant applicant) async {
    final worked = await _answer(
      applicant,
      ApplicationStatus.accepted,
      (publisher) => publisher.accept(_id, applicant.applicationId),
    );
    if (!worked) return;
    unawaited(AppHaptics.success());
    // Their chat stands there.
    setState(() => _status = ApplicationStatus.accepted);
  }

  Future<void> _decline(Applicant applicant) async {
    final name = applicant.person.name;
    final sure = await showConfirmSheet(
      context,
      title: _strings.opportunityDeclineTitle(name),
      message: _strings.opportunityDeclineBody(name),
      confirmLabel: _strings.opportunityDecline,
      cancelLabel: _strings.opportunityGoBack,
      isDanger: true,
    );
    if (!sure || !mounted) return;
    await _answer(
      applicant,
      ApplicationStatus.declined,
      (publisher) => publisher.decline(_id, applicant.applicationId),
    );
  }

  /// Sends one answer and moves [applicant] to the list of [status]. Returns
  /// whether it worked.
  Future<bool> _answer(
    Applicant applicant,
    ApplicationStatus status,
    Future<void> Function(OpportunityPublisher publisher) send,
  ) async {
    var isGone = false;
    final worked = await run(() async {
      try {
        await send(ref.read(opportunityPublisherProvider));
      } on AppException catch (error) {
        if (error.code != 'application_closed') rethrow;
        isGone = true;
      }
    });
    if (!worked || !mounted) return false;
    ref
        .read(applicantsProvider(_query(ApplicationStatus.pending)).notifier)
        .change(
          (all) => [
            for (final one in all)
              if (one.applicationId != applicant.applicationId) one,
          ],
        );
    ref.invalidate(applicantsProvider(_query(status)));
    unawaited(ref.read(itemControllerProvider(_item).notifier).reload());
    if (!isGone) return true;
    await showNewsSheet(
      context,
      title: _strings.opportunityGoneApplicant,
      message: _strings.opportunityGoneApplicantBody(applicant.person.name),
      closeLabel: _strings.opportunityOk,
    );
    return false;
  }
}
