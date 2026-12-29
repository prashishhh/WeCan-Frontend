/// Finds a phone number, an email address or a link, about as the backend
/// does.
final demoContactDetails = RegExp(
  r'@|https?:|www\.|(\d[ -]?){7,}',
  caseSensitive: false,
);
