import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/features/discovery/presentation/action_failure.dart';

/// The questions of making a community, in their order.
enum CommunityStep { name, words, place, who }

/// What the backend refused, and where it can be changed.
typedef CommunityRefusal = ({CommunityStep step, String field, String message});

/// Reads which answer [error] is about. Null when it is about none of
/// them, for example without a connection.
CommunityRefusal? communityRefusal(
  AppException error,
  AppLocalizations strings,
) {
  final field = error.field;
  if (field == null) return null;
  return (
    step: switch (field) {
      'name' || 'category' => CommunityStep.name,
      'description' || 'rules' => CommunityStep.words,
      'scope' || 'areaCode' || 'area' => CommunityStep.place,
      _ => CommunityStep.who,
    },
    field: field,
    message: isAboutText(error)
        ? actionFailureText(error, strings)
        : strings.makePlanWrongValue,
  );
}
