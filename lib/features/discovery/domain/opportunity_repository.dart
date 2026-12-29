import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/opportunity_filter.dart';
import 'package:we_can/features/discovery/domain/own_opportunity.dart';
import 'package:we_can/features/discovery/domain/plan_repository.dart';

/// Finds opportunities and applies for them. The page of one is read
/// through `ItemRepository`.
///
/// Failures are thrown as `AppException` with the backend's code.
abstract interface class OpportunityRepository {
  /// One page, the newest first. Without an [area] it covers all of Nepal.
  Future<ListPage<Opportunity>> browse({
    Area? area,
    OpportunityFilter filter = OpportunityFilter.none,
    String? cursor,
  });

  Future<List<Choice>> categories();

  /// Everything somebody can be good at, by name.
  Future<List<Choice>> skills();

  /// What the person published or is writing.
  Future<ListPage<OwnOpportunity>> own({
    PlanPeriod period = PlanPeriod.current,
    String? cursor,
  });

  /// What the person applied for. The current ones wait for an answer.
  Future<ListPage<SentApplication>> sent({
    PlanPeriod period = PlanPeriod.current,
    String? cursor,
  });

  /// Sends [introduction], from 1 to [longestIntroduction] characters. Only
  /// the person who published the opportunity reads it. Applying again while
  /// it waits changes nothing.
  Future<void> apply(String opportunityId, {required String introduction});

  Future<void> withdraw(String opportunityId, {required String applicationId});

  static const longestIntroduction = 200;

  /// How often somebody can apply for the same opportunity, when they take
  /// their application back in between.
  static const mostTries = 3;

  /// How many applications a person can send within 24 hours.
  static const aDay = 20;
}
