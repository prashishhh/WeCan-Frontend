import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/search_results.dart';

/// Searches activities, events, communities, places and opportunities.
///
/// What a person searches for can say a lot about them, so the app keeps no
/// history of it and writes it to no log. Failures are thrown as
/// `AppException`.
abstract interface class SearchRepository {
  /// Every word of [text] has to fit, and may be only the start of a word.
  /// Without an [area] all of Nepal is searched.
  Future<SearchResults> search(String text, {Area? area});

  /// The most characters the backend reads.
  static const longestText = 100;

  static const _fewestLetters = 2;

  /// Letters and the vowel signs of Nepali.
  static final _letter = RegExp(r'[\p{L}\p{M}]', unicode: true);

  static final _control = RegExp(r'\p{Cc}', unicode: true);

  /// Whether the backend accepts [text]. It refuses fewer than two letters
  /// and anything with control characters.
  static bool canSearch(String text) =>
      text.length <= longestText &&
      !_control.hasMatch(text) &&
      _letter.allMatches(text).length >= _fewestLetters;
}
