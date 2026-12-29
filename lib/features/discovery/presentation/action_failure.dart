import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';

/// What a page does after the backend refused something.
enum ActionRefusal {
  /// The profile has to be finished before anybody can take part.
  profileIncomplete,

  /// Others have to be able to see the profile first.
  profileHidden,

  /// The page is out of date, for example because the last seat went. It
  /// loads again and the button then says how it stands.
  changed,

  /// Only a message helps.
  other;

  static ActionRefusal of(AppException error) => switch (error.code) {
    'profile_incomplete' => profileIncomplete,
    'profile_hidden' => profileHidden,
    'activity_full' ||
    'activity_closed' ||
    'already_connected' ||
    'already_invited' ||
    'already_member' ||
    'already_started' ||
    'application_closed' ||
    'community_closed' ||
    'event_closed' ||
    'event_full' ||
    'host_cannot_leave' ||
    'invitation_closed' ||
    'leave_activity_first' ||
    'listing_closed' ||
    'not_open' ||
    'now_already_active' ||
    'now_ended' ||
    'now_not_longer' ||
    'owner_must_transfer' ||
    'post_deleted' ||
    'read_only' ||
    'registration_closed' ||
    'request_closed' ||
    'request_already_waiting' ||
    'role_required' => changed,
    _ => other,
  };
}

/// Whether [error] is about something the person wrote, which they can
/// correct on the spot.
bool isAboutText(AppException error) => const {
  'contact_details_not_allowed',
  'invalid_introduction',
  'invalid_note',
  'text_not_allowed',
}.contains(error.code);

/// Whether [error] only means that the phone has no connection.
bool isAboutConnection(AppException error) =>
    error.failure == AppFailure.networkUnavailable ||
    error.failure == AppFailure.timeout;

/// Explains [error] in a short sentence.
String actionFailureText(AppException error, AppLocalizations strings) {
  if (ActionRefusal.of(error) == ActionRefusal.changed) {
    return strings.actionChanged;
  }
  return switch (error.code) {
    'contact_details_not_allowed' => strings.noteNoContactDetails,
    'now_matched' => strings.nowMatchedFirst,
    'now_paused' => strings.nowPausedFirst,
    'saved_list_full' => strings.savedListFull,
    'invalid_introduction' ||
    'invalid_note' ||
    'text_not_allowed' => strings.applyTextNotAllowed,
    'already_applied' ||
    'now_unavailable' ||
    'request_too_soon' ||
    'waiting_for_check' => strings.actionNotNow,
    _ => switch (error.failure) {
      AppFailure.networkUnavailable ||
      AppFailure.timeout => strings.actionOffline,
      AppFailure.rateLimited => strings.actionTooMany,
      AppFailure.notFound => strings.actionGone,
      _ => strings.actionFailed,
    },
  };
}
