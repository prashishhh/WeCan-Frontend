import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/core/time/clock.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/opportunity_form.dart';
import 'package:we_can/features/discovery/domain/plan_link.dart';
import 'package:we_can/features/discovery/presentation/action_failure.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/area/area_picker.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/home/home_controller.dart';
import 'package:we_can/features/discovery/presentation/item/item_controller.dart';
import 'package:we_can/features/discovery/presentation/make_opportunity/widgets/opportunity_kind_step.dart';
import 'package:we_can/features/discovery/presentation/make_opportunity/widgets/opportunity_until_step.dart';
import 'package:we_can/features/discovery/presentation/make_opportunity/widgets/opportunity_where_step.dart';
import 'package:we_can/features/discovery/presentation/make_opportunity/widgets/opportunity_words_step.dart';
import 'package:we_can/features/discovery/presentation/make_plan/make_plan_providers.dart';
import 'package:we_can/features/discovery/presentation/opportunities/opportunities_controllers.dart';
import 'package:we_can/features/discovery/presentation/opportunities/opportunity_choices.dart';
import 'package:we_can/features/discovery/presentation/opportunity/last_day.dart';

/// The questions of an opportunity, in their order.
enum OpportunityStep { kind, words, where, until }

/// What the backend refused, and where it can be changed.
typedef OpportunityRefusal = ({
  OpportunityStep step,
  String field,
  String message,
});

/// Reads which answer [error] is about. Null when it is about none of them,
/// for example without a connection.
OpportunityRefusal? opportunityRefusal(
  AppException error,
  AppLocalizations strings,
) {
  switch (error.code) {
    case 'not_in_community':
      return (
        step: OpportunityStep.until,
        field: 'communityId',
        message: strings.opportunityCommunityGone,
      );
    case 'deadline_passed':
      return (
        step: OpportunityStep.until,
        field: 'deadline',
        message: strings.opportunityDayPassed,
      );
  }
  final field = error.field;
  if (field == null) return null;
  return (
    step: switch (field) {
      'category' => OpportunityStep.kind,
      'title' || 'description' => OpportunityStep.words,
      'deadline' || 'communityId' => OpportunityStep.until,
      _ => OpportunityStep.where,
    },
    field: field,
    message: switch (error.code) {
      'contact_details_not_allowed' => strings.opportunityNoContacts,
      _ when isAboutText(error) => strings.opportunityWriteWords,
      _ => strings.opportunityWrongValue,
    },
  );
}

/// The answers about an opportunity and the questions that change them. The
/// page that makes one and the page that edits one share it.
mixin OpportunityAnswers<T extends ConsumerStatefulWidget> on ActionRunner<T> {
  final _title = TextEditingController();
  final _description = TextEditingController();

  /// What was answered so far.
  OpportunityForm form = const OpportunityForm();

  /// What the backend refused, until the answer changes.
  OpportunityRefusal? refusal;

  AppLocalizations get strings => AppLocalizations.of(context);

  /// Opens the page with all skills.
  void openSkills();

  /// Shows the question that [refusal] is about.
  void showRefused(OpportunityRefusal refusal);

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  /// Goes on from [kept] answers.
  void takeForm(OpportunityForm kept) {
    _title.text = kept.title;
    _description.text = kept.description;
    setState(() => form = kept);
  }

  void changeForm(OpportunityForm changed) => setState(() {
    form = changed;
    refusal = null;
  });

  DiscoveryText discoveryText() =>
      DiscoveryText(context, today: ref.watch(todayProvider));

  Future<void> _chooseArea() async {
    final choice = await showAreaPicker(context, isAway: false);
    final area = choice?.area;
    if (area == null || !mounted) return;
    changeForm(form.copyWith(area: (value: area)));
  }

  Future<void> _chooseDay() async {
    final day = await chooseLastDay(
      context,
      now: ref.read(clockProvider)(),
      chosen: form.deadline,
    );
    if (day == null || !mounted) return;
    changeForm(form.copyWith(deadline: (value: day)));
  }

  /// One of the questions with its answers.
  Widget questionOf(OpportunityStep step) {
    // Without another choice people meet where the person is looking.
    final home = ref.watch(
      homeControllerProvider.select((state) => state.value?.home.area),
    );
    if (form.area == null && form.arrangement.needsArea && home != null) {
      form = form.copyWith(area: (value: home));
    }
    final refusal = this.refusal?.step == step ? this.refusal : null;
    return switch (step) {
      OpportunityStep.kind => _kind(refusal),
      OpportunityStep.words => OpportunityWordsStep(
        form: form,
        title: _title,
        description: _description,
        refusal: refusal,
        onChanged: changeForm,
      ),
      OpportunityStep.where => OpportunityWhereStep(
        form: form,
        message: refusal?.message,
        onChanged: changeForm,
        onArea: _chooseArea,
        onSkills: openSkills,
      ),
      OpportunityStep.until => OpportunityUntilStep(
        form: form,
        communities:
            ref.watch(planCommunitiesProvider).value ?? const <PlanLink>[],
        lastDay: furthestDay(ref.watch(currentTimeProvider)),
        message:
            refusal?.message ??
            (form.isOpenAt(ref.watch(currentTimeProvider))
                ? null
                : strings.opportunityDayPassed),
        text: discoveryText(),
        onChanged: changeForm,
        onDay: _chooseDay,
      ),
    };
  }

  Widget _kind(OpportunityRefusal? refusal) {
    final kinds = ref.watch(opportunityCategoriesProvider);
    return OpportunityKindStep(
      kinds: kinds.value ?? const <Choice>[],
      chosen: form.category,
      message: refusal?.message,
      onRetry: kinds.hasError && !kinds.isLoading
          ? () => ref.invalidate(opportunityCategoriesProvider)
          : null,
      onTap: (kind) => changeForm(form.copyWith(category: kind)),
    );
  }

  /// Whether [step] is answered well enough to go on.
  bool isAnswered(OpportunityStep step) => switch (step) {
    OpportunityStep.kind => form.category != null,
    OpportunityStep.words => form.hasWords,
    OpportunityStep.where => form.hasWhere,
    OpportunityStep.until =>
      form.isComplete && form.isOpenAt(ref.watch(currentTimeProvider)),
  };

  /// Runs [send] and leads back to an answer that was refused. Gives other
  /// refusals to [onRefused] first, which returns whether it explained them.
  /// Returns whether it worked.
  Future<bool> trySend(
    Future<void> Function() send, {
    required Future<bool> Function(AppException error) onRefused,
  }) async {
    AppException? refused;
    final worked = await run(() async {
      try {
        await send();
      } on AppException catch (error) {
        if (error.failure == AppFailure.unauthorized) rethrow;
        refused = error;
      }
    });
    if (!mounted) return false;
    final error = refused;
    if (error == null) return worked;
    final refusal = opportunityRefusal(error, strings);
    if (refusal != null) {
      // What is gone cannot stay chosen.
      if (error.code == 'not_in_community') {
        form = form.copyWith(community: (value: null));
      }
      setState(() => this.refusal = refusal);
      showRefused(refusal);
    } else if (!await onRefused(error) && mounted) {
      await explain(error);
    }
    return false;
  }

  /// Loads everything again that shows the opportunity with [id].
  void refreshOpportunity(String? id) {
    ref
      ..invalidate(ownOpportunitiesProvider)
      ..invalidate(homeControllerProvider);
    if (id != null) {
      ref.invalidate(itemControllerProvider(ItemRef(ItemType.opportunity, id)));
    }
  }
}
