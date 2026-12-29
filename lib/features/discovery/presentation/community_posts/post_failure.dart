import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/features/discovery/presentation/action_failure.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';

/// Explains beside the text why it could not be sent. Null leaves it to the
/// usual message.
String? postFailureText(
  AppException error,
  AppLocalizations strings, {
  required DiscoveryText text,
  required DateTime now,
}) => switch (error) {
  AppException(code: 'text_not_allowed') => strings.postWordsRefused,
  AppException(code: 'contact_details_not_allowed') =>
    strings.noteNoContactDetails,
  AppException(failure: AppFailure.rateLimited, :final retryAfter?) =>
    strings.postLimitUntil(text.dayAtTime(now.add(retryAfter))),
  AppException(failure: AppFailure.rateLimited) => strings.postLimit,
  _ when isAboutConnection(error) => strings.postOffline,
  _ => null,
};
