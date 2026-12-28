import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/discovery_home.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';

/// Reads what is on near the person, and what they take part in.
///
/// Failures are thrown as `AppException`.
abstract interface class DiscoveryRepository {
  /// The first screen for [area], or for the saved area when null. Looking
  /// at another area does not change the saved one.
  Future<DiscoveryHome> home({Area? area});

  /// The person's current activities and events, in any order.
  Future<List<OwnPlan>> ownPlans();

  /// The person's own approved photo, if they have one.
  Future<PhotoLinks?> ownPhoto();

  /// Finds areas by name or district. [query] has at least
  /// [shortestAreaQuery] characters.
  Future<List<Area>> searchAreas(String query);

  static const shortestAreaQuery = 2;
}
