import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/data/demo_item_repository.dart';
import 'package:we_can/features/discovery/data/demo_list_repository.dart';
import 'package:we_can/features/discovery/data/demo_opportunity_repository.dart';
import 'package:we_can/features/discovery/data/demo_profile_repository.dart';
import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/opportunity_filter.dart';
import 'package:we_can/features/discovery/domain/opportunity_form.dart';
import 'package:we_can/features/discovery/domain/opportunity_form_store.dart';
import 'package:we_can/features/discovery/domain/opportunity_parts.dart';
import 'package:we_can/features/discovery/domain/opportunity_publisher.dart';
import 'package:we_can/features/discovery/domain/opportunity_repository.dart';
import 'package:we_can/features/discovery/domain/own_opportunity.dart';
import 'package:we_can/features/discovery/domain/plan_repository.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/users/domain/account_names.dart';

import 'page_harness.dart';

/// The sample opportunities with the rules of the backend, and a way to let
/// one call fail.
final class FakeOpportunities
    implements OpportunityRepository, OpportunityPublisher {
  FakeOpportunities(this._demo);

  final DemoOpportunityRepository _demo;

  /// What a call answers instead, by its name. It stays until removed.
  final failures = <String, AppException>{};

  /// Every change that was asked for.
  final changes = <String>[];

  Future<T> _do<T>(String name, Future<T> Function() call, [String? change]) {
    if (change != null) changes.add(change);
    if (failures[name] case final failure?) return Future.error(failure);
    return call();
  }

  @override
  Future<ListPage<Opportunity>> browse({
    Area? area,
    OpportunityFilter filter = OpportunityFilter.none,
    String? cursor,
  }) => _do(
    'browse',
    () => _demo.browse(area: area, filter: filter, cursor: cursor),
  );

  @override
  Future<List<Choice>> categories() => _do('categories', _demo.categories);

  @override
  Future<List<Choice>> skills() => _do('skills', _demo.skills);

  @override
  Future<ListPage<OwnOpportunity>> own({
    PlanPeriod period = PlanPeriod.current,
    String? cursor,
  }) => _do('own', () => _demo.own(period: period, cursor: cursor));

  @override
  Future<ListPage<SentApplication>> sent({
    PlanPeriod period = PlanPeriod.current,
    String? cursor,
  }) => _do('sent', () => _demo.sent(period: period, cursor: cursor));

  @override
  Future<void> apply(String opportunityId, {required String introduction}) =>
      _do(
        'apply',
        () => _demo.apply(opportunityId, introduction: introduction),
        'apply $opportunityId: $introduction',
      );

  @override
  Future<void> withdraw(
    String opportunityId, {
    required String applicationId,
  }) => _do(
    'withdraw',
    () => _demo.withdraw(opportunityId, applicationId: applicationId),
    'withdraw $opportunityId',
  );

  @override
  Future<String> create(OpportunityForm form) =>
      _do('create', () => _demo.create(form), 'create ${form.title}');

  @override
  Future<bool> update(String id, OpportunityForm form) =>
      _do('update', () => _demo.update(id, form), 'update $id');

  @override
  Future<OpportunityForm> answers(String id) =>
      _do('answers', () => _demo.answers(id));

  @override
  Future<List<String>> draftsTitled(String title) =>
      _do('draftsTitled', () => _demo.draftsTitled(title));

  @override
  Future<void> publish(String id) =>
      _do('publish', () => _demo.publish(id), 'publish $id');

  @override
  Future<void> close(String id) =>
      _do('close', () => _demo.close(id), 'close $id');

  @override
  Future<ListPage<Applicant>> applicants(
    String opportunityId,
    ApplicationStatus status, {
    String? cursor,
  }) => _do(
    'applicants',
    () => _demo.applicants(opportunityId, status, cursor: cursor),
  );

  @override
  Future<String> accept(String opportunityId, String applicationId) => _do(
    'accept',
    () => _demo.accept(opportunityId, applicationId),
    'accept $applicationId',
  );

  @override
  Future<void> decline(String opportunityId, String applicationId) => _do(
    'decline',
    () => _demo.decline(opportunityId, applicationId),
    'decline $applicationId',
  );
}

/// Keeps a form for as long as the test runs.
final class FakeOpportunityFormStore implements OpportunityFormStore {
  OpportunityForm? kept;

  @override
  Future<OpportunityForm?> read() async => kept;

  @override
  Future<void> save(OpportunityForm form) async => kept = form;

  @override
  Future<void> clear() async => kept = null;
}

/// Everything the pages of opportunities need, on sample data.
final class OpportunityWorld {
  OpportunityWorld({bool isNewcomer = false})
    : demo = DemoDiscoveryRepository(
        clock: () => harnessNow,
        delay: Duration.zero,
        isNewcomer: isNewcomer,
      );

  final DemoDiscoveryRepository demo;
  late final items = DemoItemRepository(demo);
  late final opportunities = FakeOpportunities(DemoOpportunityRepository(demo));
  final store = FakeOpportunityFormStore();

  /// What a page asked for.
  final opened = <HomeDestination>[];
  final asked = <String>[];

  Future<void> show(
    WidgetTester tester,
    Widget page, {
    Look? look,
    bool settle = true,
  }) => showPage(
    tester,
    page,
    overrides: [
      discoveryRepositoryProvider.overrideWithValue(demo),
      itemRepositoryProvider.overrideWithValue(items),
      safetyRepositoryProvider.overrideWithValue(items),
      listRepositoryProvider.overrideWithValue(DemoListRepository(demo)),
      profileRepositoryProvider.overrideWithValue(DemoProfileRepository(demo)),
      opportunityRepositoryProvider.overrideWithValue(opportunities),
      opportunityPublisherProvider.overrideWithValue(opportunities),
      opportunityFormStoreProvider.overrideWithValue(store),
      ownNamesProvider.overrideWith(
        (ref) async =>
            const AccountNames(displayName: 'Maya', username: 'maya'),
      ),
    ],
    isDark: look?.isDark ?? false,
    scale: look?.scale ?? 1,
    size: look?.size ?? const Size(390, 844),
    settle: settle,
  );
}

/// Finds a button by its words or by what a screen reader says.
Finder button(String label) {
  final words = find.text(label);
  return words.evaluate().isEmpty ? find.bySemanticsLabel(label) : words;
}

extension OpportunityTester on WidgetTester {
  Future<void> choose(String label) async {
    final target = button(label).last;
    await ensureVisible(target);
    await pumpAndSettle();
    await tap(button(label).last);
    await pumpAndSettle();
  }

  Future<void> write(String words, {int field = 0}) async {
    await enterText(find.byType(EditableText).at(field), words);
    await pumpAndSettle();
  }

  /// Everything a finger can tap is large enough, and has a name.
  Future<void> expectEasyToTap() async {
    await expectLater(this, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(this, meetsGuideline(labeledTapTargetGuideline));
  }
}
