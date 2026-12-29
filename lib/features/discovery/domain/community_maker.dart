import 'package:we_can/features/discovery/domain/community_form.dart';
import 'package:we_can/features/discovery/domain/community_terms.dart';

/// Makes and changes the person's own communities.
///
/// Failures are thrown as `AppException` with the backend's code and, for an
/// answer that has to change, its field.
abstract interface class CommunityMaker {
  /// Saves a draft that only the person sees, and returns its id. One in 24
  /// hours. The backend takes no id from the app here, so a request without
  /// an answer is not repeated unseen.
  Future<String> create(CommunityForm form);

  /// Saves the answers again. Returns whether the team looks at the change
  /// first, while others see the community as it was.
  Future<bool> update(String communityId, CommunityForm form);

  /// Hands a draft to the team. Returns how it stands then.
  Future<CommunityStatus> publish(String communityId);

  /// Ends it for good, or deletes a draft.
  Future<void> close(String communityId);

  /// Sends the picture at [path] on the phone. The team looks at it before
  /// others see it.
  Future<void> setCover(String communityId, {required String path});

  Future<void> removeCover(String communityId);
}
