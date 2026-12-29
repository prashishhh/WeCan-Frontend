/// Finds a phone number, an email address or a link, about as the backend
/// does.
final demoContactDetails = RegExp(
  r'@|https?:|www\.|(\d[ -]?){7,}',
  caseSensitive: false,
);

/// Stands in for the backend's list of words that nobody may use.
final demoBannedWords = RegExp(r'\b(idiot|stupid)s?\b', caseSensitive: false);
