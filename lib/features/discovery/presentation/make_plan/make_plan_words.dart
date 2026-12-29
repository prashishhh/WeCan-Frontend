import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/features/discovery/presentation/action_failure.dart';

/// The questions of making a plan, in their order.
enum PlanStep { what, when, where, who }

/// What the backend refused, and where it can be changed.
typedef PlanRefusal = ({PlanStep step, String field, String message});

/// Reads which answer [error] is about. Null when it is about none of them,
/// for example without a connection.
///
/// A plan that others see already [isPublished]. Once it started, no answer
/// can be changed any more.
PlanRefusal? planRefusal(
  AppException error,
  AppLocalizations strings, {
  bool isPublished = false,
}) {
  PlanRefusal at(PlanStep step, String field, String message) =>
      (step: step, field: field, message: message);
  switch (error.code) {
    case 'place_not_listed':
      return at(PlanStep.where, 'placeId', strings.makePlanPlaceGone);
    case 'not_in_community':
      return at(PlanStep.who, 'communityId', strings.makePlanCommunityGone);
    case 'capacity_below_members':
      return at(PlanStep.who, 'capacity', strings.makePlanBelowMembers);
    case 'capacity_below_registered':
      return at(PlanStep.who, 'capacity', strings.makePlanBelowRegistered);
    case 'already_started' when !isPublished:
      return at(PlanStep.when, 'time', strings.makePlanTimeProblem('past'));
  }
  final field = error.field;
  if (field == null) return null;
  final message = isAboutText(error)
      ? actionFailureText(error, strings)
      : strings.makePlanWrongValue;
  final step = switch (field) {
    'title' || 'description' || 'category' => PlanStep.what,
    'time' || 'startsAt' || 'endsAt' || 'timeZone' => PlanStep.when,
    'areaCode' ||
    'meetingPlace' ||
    'placeShownTo' ||
    'placeId' ||
    'venue' ||
    'onlineLink' => PlanStep.where,
    _ => PlanStep.who,
  };
  return at(step, field, message);
}

/// Explains a refusal that no single answer can change. Null leaves it to
/// the usual message.
String? planFailureText(AppException error, AppLocalizations strings) =>
    switch (error.code) {
      'waiting_for_check' => strings.makePlanWaits,
      'already_started' ||
      'activity_closed' ||
      'event_closed' => strings.makePlanAlreadyOver,
      _ => switch (error.failure) {
        AppFailure.rateLimited => strings.makePlanLimit,
        AppFailure.notFound => strings.makePlanSwitchedOff,
        _ => null,
      },
    };

/// How long something lasts, such as "1 day 3 hours".
String planLength(Duration length, AppLocalizations strings) {
  final hours = length.inHours % 24;
  final minutes = length.inMinutes % 60;
  return [
    if (length.inDays > 0) strings.makePlanDays(length.inDays),
    if (hours > 0) strings.makePlanHours(hours),
    if (minutes > 0) strings.makePlanMinutes(minutes),
  ].join(' ');
}
