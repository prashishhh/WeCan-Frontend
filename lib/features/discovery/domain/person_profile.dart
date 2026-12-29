import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';

/// One photo of somebody. The [id] only serves to report it.
typedef PersonPhoto = ({String id, PhotoLinks links});

/// A request that waits for the person's answer. The [introduction] is null
/// when its sender wrote nothing.
typedef ReceivedRequest = ({String? introduction, DateTime expiresAt});

/// The profile of somebody who appears in People.
final class PersonProfile {
  const PersonProfile({
    required this.person,
    required this.bio,
    required this.interests,
    required this.languages,
    required this.photos,
    this.request,
  });

  final Person person;
  final String bio;

  /// Names of all their interests, also those both have.
  final List<String> interests;
  final List<String> languages;
  final List<PersonPhoto> photos;

  /// Only there while they wait for the person's answer. `contactId` of the
  /// [person] is the one to answer.
  final ReceivedRequest? request;

  /// The interests that only they have.
  List<String> get otherInterests => [
    for (final interest in interests)
      if (!person.sharedInterests.contains(interest)) interest,
  ];
}
