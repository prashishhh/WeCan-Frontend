import 'package:phone_numbers_parser/metadata.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';
import 'package:we_can/features/registration/presentation/start/countries.dart';

/// Why a typed mobile number or email address cannot be used yet.
enum ContactProblem {
  /// Nothing has been typed.
  empty,

  /// The text is not a valid mobile number for the chosen country.
  invalidPhone,

  /// The text is not a valid email address.
  invalidEmail,
}

/// The result of checking what was typed: either a [destination] ready to
/// send to the backend, or the [problem] that prevents it.
final class ContactCheck {
  const ContactCheck._(this.destination, this.problem);

  /// A usable destination: E.164 for phones, trimmed text for email.
  const ContactCheck.valid(String destination) : this._(destination, null);

  /// An unusable input and the reason.
  const ContactCheck.invalid(ContactProblem problem) : this._(null, problem);

  final String? destination;
  final ContactProblem? problem;

  bool get isValid => destination != null;

  /// Checks [input] as a mobile number in [country], or in the country its
  /// leading "+code" names. Only mobile numbers are accepted, since the
  /// code is sent by WhatsApp. Returns the number in E.164 form, such as +9779841234567.
  static ContactCheck phone(String input, Country country) {
    final text = input.trim();
    if (text.isEmpty) return const ContactCheck.invalid(ContactProblem.empty);
    try {
      final number = text.startsWith('+')
          ? PhoneNumber.parse(text)
          : PhoneNumber.parse(
              text,
              destinationCountry: IsoCode.fromJson(country.isoCode),
            );
      return number.isValid(type: PhoneNumberType.mobile)
          ? ContactCheck.valid(number.international)
          : const ContactCheck.invalid(ContactProblem.invalidPhone);
    } on PhoneNumberException {
      return const ContactCheck.invalid(ContactProblem.invalidPhone);
    }
  }

  /// Longest address the email standards allow.
  static const maxEmailLength = 254;

  /// One "@", a non-empty local part, and a domain with a dot and at least
  /// a two-letter ending. The backend makes the final decision by sending
  /// the code; this only catches typing mistakes early.
  static final _email = RegExp(r'^[^\s@]+@[^\s@.]+(\.[^\s@.]+)*\.[^\s@.]{2,}$');

  /// Checks [input] as an email address and returns it trimmed.
  static ContactCheck email(String input) {
    final text = input.trim();
    if (text.isEmpty) return const ContactCheck.invalid(ContactProblem.empty);
    if (text.length > maxEmailLength || !_email.hasMatch(text)) {
      return const ContactCheck.invalid(ContactProblem.invalidEmail);
    }
    return ContactCheck.valid(text);
  }

  /// An example mobile number for [country] in its national format, used as
  /// the field's placeholder, without the trunk prefix, since the dialling
  /// code sits beside the field.
  static String exampleFor(Country country) {
    final iso = IsoCode.fromJson(country.isoCode);
    final example = metadataExamplesByIsoCode[iso]?.mobile ?? '';
    if (example.isEmpty) return '';
    return PhoneNumber.parse(
      example,
      destinationCountry: iso,
    ).format(format: PhoneNumberFormat.nsn);
  }
}
