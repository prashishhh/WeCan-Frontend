import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/now_session.dart';
import 'package:we_can/features/discovery/domain/profile_step.dart';

/// The first screen, as the backend's `GetDiscoveryHome` sends it.
///
/// A list is null while its feature is switched off, and empty when nothing
/// fits. The app hides the first case and explains the second.
final class DiscoveryHome {
  const DiscoveryHome({
    required this.area,
    this.missing = const [],
    this.unread = 0,
    this.nowIsOn = true,
    this.nowSession,
    this.people,
    this.activities,
    this.events,
    this.communities,
    this.places,
    this.opportunities,
  });

  /// The area the lists are about. Null means all of Nepal.
  final Area? area;

  /// What the profile still needs. Empty when it is complete.
  final List<ProfileStep> missing;

  /// Unread notifications. 100 means 100 or more.
  final int unread;

  /// Whether WE CAN NOW is switched on.
  final bool nowIsOn;

  /// The person's own open session, if any.
  final NowSession? nowSession;

  final List<Person>? people;
  final List<Activity>? activities;
  final List<Event>? events;
  final List<Community>? communities;
  final List<Place>? places;
  final List<Opportunity>? opportunities;

  bool get profileIsComplete => missing.isEmpty;

  /// When the first picture link on the page stops working. Null when the
  /// page has no pictures.
  DateTime? get photosExpireAt {
    final photos = [
      for (final person in people ?? const <Person>[]) ?person.photo,
      for (final activity in activities ?? const <Activity>[])
        ?activity.hostPhoto,
      for (final event in events ?? const <Event>[]) ?event.cover,
      for (final community in communities ?? const <Community>[])
        ?community.cover,
      for (final place in places ?? const <Place>[]) ?place.cover,
    ];
    if (photos.isEmpty) return null;
    return photos
        .map((photo) => photo.expiresAt)
        .reduce((a, b) => a.isBefore(b) ? a : b);
  }
}
