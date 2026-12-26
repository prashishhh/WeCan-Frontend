/// Reads a verification code from copied text, as WhatsApp's "Copy code"
/// button leaves it.
///
/// Spaces are ignored, so "654 321" works. Anything else, including a
/// longer message around the digits, gives null: Paste code fills the
/// boxes only when the clipboard holds just the code.
String? pastedCode(String? text, {int length = 6}) {
  if (text == null) return null;
  final compact = text.replaceAll(RegExp(r'\s'), '');
  return RegExp('^[0-9]{$length}\$').hasMatch(compact) ? compact : null;
}
