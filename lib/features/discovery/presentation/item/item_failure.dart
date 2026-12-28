import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';

/// What the page does after the backend refused something.
enum ItemRefusal {
  /// The profile has to be finished before anybody can take part.
  profileIncomplete,

  /// The page is out of date, for example because the last seat went. It
  /// loads again and the button then says how it stands.
  changed,

  /// Only a message helps.
  other;

  static ItemRefusal of(AppException error) => switch (error.code) {
    'profile_incomplete' => profileIncomplete,
    'activity_full' ||
    'activity_closed' ||
    'already_connected' ||
    'already_member' ||
    'already_started' ||
    'application_closed' ||
    'community_closed' ||
    'event_closed' ||
    'event_full' ||
    'listing_closed' ||
    'not_open' ||
    'read_only' ||
    'registration_closed' ||
    'request_already_waiting' => changed,
    _ => other,
  };
}

/// Explains [error] in a short sentence.
String itemFailureText(AppException error, AppLocalizations strings) {
  if (ItemRefusal.of(error) == ItemRefusal.changed) {
    return strings.actionChanged;
  }
  return switch (error.code) {
    'profile_hidden' => strings.actionProfileHidden,
    'saved_list_full' => strings.savedListFull,
    'text_not_allowed' => strings.applyTextNotAllowed,
    'already_applied' ||
    'request_closed' ||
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
