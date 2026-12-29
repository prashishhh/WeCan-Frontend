import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/own_profile.dart';
import 'package:we_can/features/discovery/domain/profile_photo.dart';

/// The person's own profile: what they say, whether others can see it, and
/// their photos.
///
/// Failures are thrown as `AppException`. Nothing here is sent again by
/// itself.
abstract interface class ProfileRepository {
  Future<OwnProfile> profile();

  /// Replaces every answer. Unfinished ones may be left open, but not while
  /// others can see the profile: then it throws `profile_incomplete`.
  Future<OwnProfile> save(ProfileAnswers answers);

  /// Lets others find the person, who agreed to the document [consentId].
  ///
  /// Throws `consent_outdated` when there is a newer document to show, and
  /// `profile_incomplete` when something is missing.
  Future<void> show({required String consentId});

  /// Always works, at once, and keeps the answers. It ends a WE CAN NOW
  /// session.
  Future<void> hide();

  /// What people can be into, and which languages they can speak.
  Future<List<Choice>> interests();
  Future<List<Choice>> languages();

  /// The person's photos in their order. The ones of the last 30 days that
  /// were refused come with them.
  Future<List<ProfilePhoto>> photos();

  /// Sends the picture at [path] to be checked. With [replaces] it takes
  /// the place of that photo, which others see until the new one is
  /// approved. [onSent] says how much of it is on its way, up to 1.
  /// Completing [cancel] stops it.
  ///
  /// When the answer gets lost the photo may be there all the same, so read
  /// [photos] before it is sent again.
  Future<List<ProfilePhoto>> addPhoto(
    String path, {
    String? replaces,
    void Function(double part)? onSent,
    Future<void>? cancel,
  });

  /// Puts the photos in the order of [ids], which names every one that has
  /// a place. Throws `first_photo_needs_face` when the first approved one
  /// does not show the person.
  Future<List<ProfilePhoto>> orderPhotos(List<String> ids);

  /// Takes a photo away for good. Without an approved one that shows the
  /// person, the profile is hidden.
  Future<List<ProfilePhoto>> removePhoto(String id);
}
