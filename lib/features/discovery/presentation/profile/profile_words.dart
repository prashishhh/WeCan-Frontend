import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/now_intent.dart';
import 'package:we_can/features/discovery/presentation/profile/profile_controller.dart';

/// Turns the person's own answers into words.
extension ProfileWords on ProfileData {
  /// In the order the app offers them, not the one they were chosen in.
  String intentsText(AppLocalizations strings) => [
    for (final intent in NowIntent.values)
      if (answers.intents.contains(intent)) strings.nowIntent(intent.name),
  ].join(', ');

  String get interestsText => _names(interests, answers.interests);
  String get languagesText => _names(languages, answers.languages);

  static String _names(List<Choice> all, Set<String> codes) => [
    for (final one in all)
      if (codes.contains(one.code)) one.name,
  ].join(', ');
}
