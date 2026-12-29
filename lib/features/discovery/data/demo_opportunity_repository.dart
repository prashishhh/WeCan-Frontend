import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/data/demo_groups.dart';
import 'package:we_can/features/discovery/data/demo_opportunities.dart';
import 'package:we_can/features/discovery/data/demo_opportunity.dart';
import 'package:we_can/features/discovery/data/demo_participation.dart';
import 'package:we_can/features/discovery/data/demo_skills.dart';
import 'package:we_can/features/discovery/data/demo_text_check.dart';
import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/opportunity_filter.dart';
import 'package:we_can/features/discovery/domain/opportunity_form.dart';
import 'package:we_can/features/discovery/domain/opportunity_parts.dart';
import 'package:we_can/features/discovery/domain/opportunity_publisher.dart';
import 'package:we_can/features/discovery/domain/opportunity_repository.dart';
import 'package:we_can/features/discovery/domain/own_opportunity.dart';
import 'package:we_can/features/discovery/domain/plan_repository.dart';

/// Opportunities that live on the phone only, with the rules of the backend.
/// Nobody ever finishes the check of the team in the demo.
final class DemoOpportunityRepository
    implements OpportunityRepository, OpportunityPublisher {
  DemoOpportunityRepository(this._discovery);

  final DemoDiscoveryRepository _discovery;

  DemoParticipation get _state => _discovery.participation;
  DemoOpportunities get _all => DemoOpportunities(_discovery);

  /// When the person made one. Throwing it away does not give it back.
  final _madeAt = <DateTime>[];
  var _made = 0;

  static const _day = Duration(days: 1);

  /// The title of a declined application whose opportunity is gone.
  static const _gone = 'Photos for a small museum';

  Future<void> _wait() => Future<void>.delayed(_discovery.delay);

  static AppException _refuse(String code) =>
      AppException(AppFailure.validation, statusCode: 409, code: code);

  static ListPage<T> _page<T>(List<T> items, String? cursor) {
    final start = int.tryParse(cursor ?? '') ?? 0;
    final end = start + ListPage.size;
    return ListPage(
      items.skip(start).take(ListPage.size).toList(),
      nextCursor: end < items.length ? '$end' : null,
    );
  }

  @override
  Future<ListPage<Opportunity>> browse({
    Area? area,
    OpportunityFilter filter = OpportunityFilter.none,
    String? cursor,
  }) async {
    await _wait();
    bool fits(Opportunity one) =>
        (area == null || one.area == area) &&
        (filter.categories.isEmpty ||
            filter.categories.contains(one.category.code)) &&
        (filter.arrangement == null ||
            one.arrangement == filter.arrangement ||
            one.arrangement == WorkArrangement.both) &&
        (filter.skills.isEmpty ||
            one.skills.any((skill) => filter.skills.contains(skill.code)));
    return _page(_all.published.where(fits).toList(), cursor);
  }

  @override
  Future<List<Choice>> categories() async =>
      DemoDiscoveryRepository.opportunityCategories;

  @override
  Future<List<Choice>> skills() async => demoSkills;

  @override
  Future<ListPage<OwnOpportunity>> own({
    PlanPeriod period = PlanPeriod.current,
    String? cursor,
  }) async {
    await _wait();
    return _page([
      for (final MapEntry(key: id, value: one) in _state.opportunities.entries)
        if (one.status.isOver == (period == PlanPeriod.past))
          OwnOpportunity(
            id: id,
            title: one.form.title.trim(),
            status: one.status,
            closesAt: one.closesAt,
            waiting: _applicants(id, ApplicationStatus.pending).length,
          ),
    ], cursor);
  }

  @override
  Future<ListPage<SentApplication>> sent({
    PlanPeriod period = PlanPeriod.current,
    String? cursor,
  }) async {
    await _wait();
    final isPast = period == PlanPeriod.past;
    return _page([
      for (final one in _all.published)
        if (_state.applications[one.id] case final sent?
            when (sent.status != ApplicationStatus.pending) == isPast)
          SentApplication(
            id: one.id,
            title: one.title,
            status: sent.status,
            opportunityId: one.id,
          ),
      if (isPast && !_discovery.isNewcomer)
        const SentApplication(
          id: 'museum',
          title: _gone,
          status: ApplicationStatus.declined,
        ),
    ], cursor);
  }

  @override
  Future<void> apply(
    String opportunityId, {
    required String introduction,
  }) async {
    await _wait();
    _discovery.needProfile(visible: true);
    if (demoBannedWords.hasMatch(introduction)) {
      throw const AppException(
        AppFailure.validation,
        statusCode: 400,
        code: 'text_not_allowed',
        field: 'introduction',
      );
    }
    final before = _state.applications[opportunityId];
    switch (before?.status) {
      case null:
        _state.applications[opportunityId] = DemoApplication();
      case ApplicationStatus.pending || ApplicationStatus.accepted:
        break;
      case ApplicationStatus.withdrawn
          when before!.tries < OpportunityRepository.mostTries:
        before
          ..status = ApplicationStatus.pending
          ..tries += 1;
      case ApplicationStatus.withdrawn || ApplicationStatus.declined:
        throw _refuse('already_applied');
    }
  }

  @override
  Future<void> withdraw(
    String opportunityId, {
    required String applicationId,
  }) async {
    await _wait();
    final sent = _state.applications[opportunityId];
    if (sent?.status != ApplicationStatus.pending) {
      throw _refuse('application_closed');
    }
    sent!.status = ApplicationStatus.withdrawn;
  }

  /// Refuses what the backend would refuse in the words.
  static void _check(OpportunityForm form) {
    for (final (field, text) in [
      ('title', form.title),
      ('description', form.description),
    ]) {
      final code = demoContactDetails.hasMatch(text)
          ? 'contact_details_not_allowed'
          : demoBannedWords.hasMatch(text)
          ? 'text_not_allowed'
          : null;
      if (code == null) continue;
      throw AppException(
        AppFailure.validation,
        statusCode: 400,
        code: code,
        field: field,
      );
    }
  }

  @override
  Future<String> create(OpportunityForm form) async {
    await _wait();
    _check(form);
    final now = _discovery.clock();
    _madeAt.removeWhere((at) => !at.add(_day).isAfter(now));
    if (_madeAt.length >= OpportunityLimits.aDay) {
      throw AppException(
        AppFailure.rateLimited,
        statusCode: 429,
        code: 'rate_limited',
        retryAfter: _madeAt.first.add(_day).difference(now),
      );
    }
    _madeAt.add(now);
    final id = 'made-${++_made}';
    // The newest one leads the list.
    final others = {..._state.opportunities};
    _state.opportunities
      ..clear()
      ..[id] = DemoOpportunity(form)
      ..addAll(others);
    return id;
  }

  @override
  Future<bool> update(String id, OpportunityForm form) async {
    await _wait();
    _check(form);
    final one = _all.own(id);
    switch (one.status) {
      case OpportunityStatus.draft:
        one.form = form;
        return false;
      case OpportunityStatus.waitingForCheck:
        throw _refuse('waiting_for_check');
      case OpportunityStatus.published:
        // The last day and the community need no check.
        one.form = one.form.copyWith(
          deadline: (value: form.deadline),
          community: (value: form.community),
        );
        final waits = !_isSame(one.form, form);
        one
          ..change = waits ? form : null
          ..refusal = null;
        return waits;
      case OpportunityStatus.closed || OpportunityStatus.expired:
        throw _refuse('listing_closed');
    }
  }

  static bool _isSame(OpportunityForm a, OpportunityForm b) {
    Set<String> codes(OpportunityForm form) => {
      for (final skill in form.skills) skill.code,
    };
    return a.title.trim() == b.title.trim() &&
        a.description.trim() == b.description.trim() &&
        a.category?.code == b.category?.code &&
        a.arrangement == b.arrangement &&
        a.area == b.area &&
        a.skills.length == b.skills.length &&
        codes(a).containsAll(codes(b));
  }

  @override
  Future<OpportunityForm> answers(String id) async {
    await _wait();
    final one = _all.own(id);
    final words = one.change ?? one.form;
    return OpportunityForm(
      title: words.title,
      description: words.description,
      category: words.category,
      arrangement: words.arrangement,
      area: words.area,
      skills: words.skills,
      deadline: one.form.deadline,
      community: one.form.community,
      closesAt: one.closesAt,
      savedId: id,
      status: one.status,
      wasRefused: one.refusal != null,
      wasSent: true,
    );
  }

  @override
  Future<List<String>> draftsTitled(String title) async {
    await _wait();
    return [
      for (final MapEntry(key: id, value: one) in _state.opportunities.entries)
        if (one.status == OpportunityStatus.draft &&
            one.form.title.trim() == title)
          id,
    ];
  }

  @override
  Future<void> publish(String id) async {
    await _wait();
    _discovery.needProfile();
    final one = _all.own(id);
    if (one.status.isOver) throw _refuse('listing_closed');
    if (!one.form.isOpenAt(_discovery.clock())) {
      throw _refuse('deadline_passed');
    }
    if (one.status != OpportunityStatus.draft) return;
    one
      ..status = OpportunityStatus.waitingForCheck
      ..refusal = null;
  }

  @override
  Future<void> close(String id) async {
    await _wait();
    final one = _all.own(id);
    if (one.status.isOver) return;
    // Nobody ever saw it, so it does not stay among the closed ones.
    if (one.publishedAt == null) {
      _state.opportunities.remove(id);
      return;
    }
    one
      ..status = OpportunityStatus.closed
      ..closedAt = _discovery.clock()
      ..change = null;
  }

  List<Applicant> _applicants(String id, ApplicationStatus status) => [
    for (final MapEntry(key: userId, value: one)
        in _all.own(id).applicants.entries)
      if (one.status == status && !_state.blocked.contains(userId))
        Applicant(
          applicationId: '$id-$userId',
          person: DemoGroups(_discovery).person(userId),
          status: status,
          introduction: one.introduction,
          appliedAt: one.appliedAt,
          conversationId: status == ApplicationStatus.accepted ? userId : null,
        ),
  ]..sort((a, b) => b.appliedAt.compareTo(a.appliedAt));

  @override
  Future<ListPage<Applicant>> applicants(
    String opportunityId,
    ApplicationStatus status, {
    String? cursor,
  }) async {
    await _wait();
    return _page(_applicants(opportunityId, status), cursor);
  }

  Future<String> _answer(
    String opportunityId,
    String applicationId,
    ApplicationStatus status,
  ) async {
    await _wait();
    final userId = applicationId.substring(opportunityId.length + 1);
    final one = _all.own(opportunityId).applicants[userId];
    if (one == null || one.status != ApplicationStatus.pending) {
      throw _refuse('application_closed');
    }
    one.status = status;
    return userId;
  }

  @override
  Future<String> accept(String opportunityId, String applicationId) async {
    final userId = await _answer(
      opportunityId,
      applicationId,
      ApplicationStatus.accepted,
    );
    _state.openApplicationChat(userId, _discovery.clock());
    return userId;
  }

  @override
  Future<void> decline(String opportunityId, String applicationId) =>
      _answer(opportunityId, applicationId, ApplicationStatus.declined);
}
