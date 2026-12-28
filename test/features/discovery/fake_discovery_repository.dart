import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/discovery_home.dart';
import 'package:we_can/features/discovery/domain/discovery_repository.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';

/// Answers at once with what a test puts in it.
final class FakeDiscoveryRepository implements DiscoveryRepository {
  FakeDiscoveryRepository(this.answer);

  DiscoveryHome answer;
  AppException? homeFailure;
  AppException? plansFailure;
  List<OwnPlan> plans = [];
  List<Area> areas = [];

  /// The area of each call for the first screen.
  final asked = <Area?>[];
  final searched = <String>[];

  @override
  Future<DiscoveryHome> home({Area? area}) async {
    asked.add(area);
    if (homeFailure case final failure?) throw failure;
    return answer;
  }

  @override
  Future<List<OwnPlan>> ownPlans() async {
    if (plansFailure case final failure?) throw failure;
    return plans;
  }

  @override
  Future<PhotoLinks?> ownPhoto() async => null;

  @override
  Future<List<Area>> searchAreas(String query) async {
    searched.add(query);
    return areas;
  }
}
