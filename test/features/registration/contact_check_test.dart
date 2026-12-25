import 'package:flutter_test/flutter_test.dart';
import 'package:we_can/features/registration/presentation/start/contact_check.dart';
import 'package:we_can/features/registration/presentation/start/countries.dart';

void main() {
  final unitedStates = countries.singleWhere((c) => c.isoCode == 'US');

  group('phone', () {
    test('a Nepali mobile number becomes E.164', () {
      final check = ContactCheck.phone('984-1234567', nepal);
      expect(check.destination, '+9779841234567');
    });

    test('spaces and a leading plus code are accepted', () {
      expect(
        ContactCheck.phone(' +977 984 123 4567 ', unitedStates).destination,
        '+9779841234567',
      );
    });

    test('empty, too short, landline and nonsense input are refused', () {
      expect(ContactCheck.phone('  ', nepal).problem, ContactProblem.empty);
      for (final input in ['984', '01-4412345', 'abc', '+999123']) {
        expect(
          ContactCheck.phone(input, nepal).problem,
          ContactProblem.invalidPhone,
          reason: input,
        );
      }
    });

    test('every listed country has a valid example placeholder', () {
      for (final country in countries) {
        final example = ContactCheck.exampleFor(country);
        if (example.isEmpty) continue;
        expect(
          ContactCheck.phone(example, country).isValid,
          isTrue,
          reason: country.isoCode,
        );
      }
      expect(ContactCheck.exampleFor(nepal), isNotEmpty);
    });
  });

  group('email', () {
    test('a normal address is trimmed and accepted', () {
      expect(
        ContactCheck.email('  sita.sharma+we@mail.com.np ').destination,
        'sita.sharma+we@mail.com.np',
      );
    });

    test('obvious mistakes are refused', () {
      expect(ContactCheck.email('').problem, ContactProblem.empty);
      for (final input in [
        'sita',
        'sita@',
        '@mail.com',
        'sita@mail',
        'sita@mail.c',
        'sita@@mail.com',
        'sita sharma@mail.com',
        'sita@mail..com',
        '${'a' * 250}@b.com',
      ]) {
        expect(
          ContactCheck.email(input).problem,
          ContactProblem.invalidEmail,
          reason: input,
        );
      }
    });
  });

  test('flags are built from the ISO code', () {
    expect(nepal.flag, '🇳🇵');
    expect(countries.where((c) => c.isoCode == 'NP'), [nepal]);
  });
}
