import 'package:we_can/features/discovery/domain/photo_links.dart';

/// Where the check by the team stands. Others see approved photos only.
enum PhotoState { waiting, approved, refused }

/// Why the team refused a photo. The names are the backend's codes in camel
/// case. The app says [other] for a code it does not know.
enum PhotoRefusal { notYourself, unclear, objectionable, contactDetails, other }

/// One photo of the person's own profile.
final class ProfilePhoto {
  const ProfilePhoto({
    required this.id,
    required this.state,
    required this.links,
    this.isMain = false,
    this.showsFace = false,
    this.refusal,
    this.replaces,
  });

  final String id;
  final PhotoState state;
  final PhotoLinks links;

  /// Whether it is the one people see first.
  final bool isMain;

  /// What the team found. False until it has looked.
  final bool showsFace;

  /// Only for a refused photo.
  final PhotoRefusal? refusal;

  /// The approved photo whose place this one takes once it is approved.
  final String? replaces;

  bool get isApproved => state == PhotoState.approved;
  bool get isWaiting => state == PhotoState.waiting;
  bool get isRefused => state == PhotoState.refused;

  /// Whether it takes up one of the [most] places.
  bool get hasPlace => !isRefused && replaces == null;

  /// How many photos a profile can have.
  static const most = 4;

  /// How many can be sent in 24 hours.
  static const aDay = 10;
}

extension ProfilePhotos on List<ProfilePhoto> {
  /// Those that have a place, in their order.
  List<ProfilePhoto> get placed => [
    for (final photo in this)
      if (photo.hasPlace) photo,
  ];

  bool get hasRoom => placed.length < ProfilePhoto.most;

  /// The approved photos that show the person. Without one the profile
  /// cannot be seen.
  Iterable<ProfilePhoto> get faces =>
      where((photo) => photo.isApproved && photo.showsFace);

  /// Whether the team still has to look at the photo that may be the first
  /// to show the person.
  bool get waitForFace => faces.isEmpty && any((photo) => photo.isWaiting);

  /// Whether taking [photo] away leaves nothing that shows the person.
  bool isOnlyFace(ProfilePhoto photo) =>
      faces.length == 1 && faces.single.id == photo.id;
}
