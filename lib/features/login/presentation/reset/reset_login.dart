import 'package:phone_numbers_parser/phone_numbers_parser.dart';

/// Reads what was typed into "Email or phone number" as the `login` the
/// reset API takes: a trimmed email address, or a mobile number in
/// international form. A number without "+" is read as a Nepal number.
///
/// Returns null when the text is neither. The server makes the final
/// decision; this only catches typing mistakes early.
String? resetLogin(String input) {
  final text = input.trim();
  if (text.isEmpty) return null;
  if (text.contains('@')) {
    return text.length <= _maxEmailLength && _email.hasMatch(text)
        ? text
        : null;
  }
  try {
    final number = text.startsWith('+')
        ? PhoneNumber.parse(text)
        : PhoneNumber.parse(text, destinationCountry: IsoCode.NP);
    return number.isValid(type: PhoneNumberType.mobile)
        ? number.international
        : null;
  } on PhoneNumberException {
    return null;
  }
}

/// Longest address the email standards allow.
const _maxEmailLength = 254;

/// One "@", a non-empty local part, and a domain with a dot and at least a
/// two-letter ending.
final _email = RegExp(r'^[^\s@]+@[^\s@.]+(\.[^\s@.]+)*\.[^\s@.]{2,}$');
