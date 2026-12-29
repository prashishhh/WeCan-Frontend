import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/now_intent.dart';

/// "Trekking, cycling and cooking": words as one sentence. Only the first
/// one keeps its capital.
String asSentence(List<String> words, AppLocalizations strings) {
  final parts = [
    for (final (index, word) in words.indexed)
      index == 0 ? word : lowerFirst(word),
  ];
  return parts.length < 2
      ? parts.join()
      : strings.meetAnd(
          parts.sublist(0, parts.length - 1).join(', '),
          parts.last,
        );
}

String lowerFirst(String word) =>
    word.isEmpty ? word : '${word[0].toLowerCase()}${word.substring(1)}';

String _wants(Iterable<NowIntent> intents, AppLocalizations strings) =>
    lowerFirst(
      asSentence([
        for (final intent in intents) strings.nowIntent(intent.name),
      ], strings),
    );

/// How a card says who somebody is. What both like leads everywhere.
extension PersonText on Person {
  /// More words would not be read, and the page of the person has them all.
  static const _mostWords = 3;

  List<String> get _words => sharedInterests.take(_mostWords).toList();

  /// "Trekking and cooking", or what they look for when nothing is shared.
  String headline(AppLocalizations strings) => sharedInterests.isNotEmpty
      ? asSentence(_words, strings)
      : intents.isEmpty
      ? displayName
      : strings.meetLookingFor(_wants(intents.take(1), strings));

  /// "You both like" and the words after it in one or two lines, for a card
  /// that fills the screen.
  ({String lead, List<String> lines}) bigWords(AppLocalizations strings) {
    if (sharedInterests.isEmpty) {
      return (
        lead: strings.profileLookingFor,
        lines: [
          if (intents.isEmpty)
            displayName
          else
            strings.nowIntent(intents.first.name),
        ],
      );
    }
    final words = _words;
    if (words.length == 1) {
      return (lead: strings.meetYouBothLike, lines: words);
    }
    return (
      lead: strings.meetYouBothLike,
      // "Trekking", and "and cooking" on a line of its own.
      lines: [
        words
            .sublist(0, words.length - 1)
            .indexed
            .map((one) => one.$1 == 0 ? one.$2 : lowerFirst(one.$2))
            .join(', '),
        strings.meetAnd('', lowerFirst(words.last)).trim(),
      ],
    );
  }

  /// What they look for, below a card. Null when [bigWords] said it all.
  String? wantsBelow(AppLocalizations strings) {
    if (sharedInterests.isNotEmpty) {
      return intents.isEmpty
          ? null
          : strings.meetLookingFor(_wants(intents, strings));
    }
    final others = intents.skip(1);
    return others.isEmpty
        ? null
        : strings.meetAlsoLookingFor(_wants(others, strings));
  }

  /// "Trekking and cooking" in the middle of a sentence.
  String sharedInText(AppLocalizations strings) =>
      lowerFirst(asSentence(_words, strings));

  /// "Kiran, 24", or the name alone when the age is not shown.
  String nameAndAge(AppLocalizations strings) => switch (age) {
    final age? => strings.meetNameAge(displayName, age),
    null => displayName,
  };

  /// "In your city", or the city. Never how far away it is.
  String place(AppLocalizations strings) =>
      sameArea ? strings.personInYourCity : area.name;

  /// "24, in your city", for the page of the person.
  String ageAndPlace(AppLocalizations strings) => switch (age) {
    final age? =>
      sameArea
          ? strings.meetAgeYourCity(age)
          : strings.profileAgeCity(age, area.name),
    null => place(strings),
  };
}
