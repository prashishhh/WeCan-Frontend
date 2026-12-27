import 'package:flutter_test/flutter_test.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/features/registration/data/demo_registration_repository.dart';
import 'package:we_can/features/registration/domain/code_verification.dart';
import 'package:we_can/features/registration/domain/personal_details.dart';
import 'package:we_can/features/registration/domain/registration_channel.dart';
import 'package:we_can/features/registration/domain/username_availability.dart';

void main() {
  final demo = DemoRegistrationRepository(
    termsUrl: Uri.parse('https://we-can.test/terms'),
    privacyUrl: Uri.parse('https://we-can.test/privacy'),
  );

  test('masks the destination and keeps the channel on resend', () async {
    final sent = await demo.start(
      destination: 'prashish@example.com',
      channel: RegistrationChannel.email,
      idempotencyKey: 'k',
    );
    expect(sent.maskedDestination, 'p•••@example.com');
    final again = await demo.resendCode(
      registrationId: sent.registrationId,
      idempotencyKey: 'k2',
    );
    expect(again.channel, RegistrationChannel.email);
    expect(again.maskedDestination, sent.maskedDestination);
  });

  test('123456 verifies, 000000 has an account, others are wrong', () async {
    expect(
      await demo.verifyCode(registrationId: 'r', code: '123456'),
      isA<CodeVerified>(),
    );
    expect(
      await demo.verifyCode(registrationId: 'r', code: '000000'),
      isA<AccountAlreadyExists>(),
    );
    await expectLater(
      demo.verifyCode(registrationId: 'r', code: '111111'),
      throwsA(
        isA<AppException>().having(
          (e) => e.code,
          'code',
          'invalid_or_expired_code',
        ),
      ),
    );
  });

  test(
    'demo usernames: a few are taken and suggestions use the name',
    () async {
      expect(await demo.suggestUsernames(), contains('alex.morgan'));
      await demo.savePersonalDetails(
        PersonalDetails(
          fullName: 'Sam Lee',
          displayName: 'Sam',
          dateOfBirth: DateTime.utc(1995, 2, 18),
        ),
      );
      expect(await demo.suggestUsernames(), contains('sam.lee'));
      expect(await demo.checkUsername('admin'), UsernameAvailability.taken);
      expect(
        await demo.checkUsername('prashish'),
        UsernameAvailability.available,
      );
      expect(await demo.checkUsername('.bad'), UsernameAvailability.notAllowed);
      expect(await demo.saveUsername('prashish'), 'consents');
    },
  );

  test('demo agreements and password', () async {
    final documents = await demo.registrationDocuments();
    expect(documents.where((d) => d.required), hasLength(2));
    await expectLater(
      demo.completeRegistration(password: 'password123456789'),
      throwsA(isA<AppException>()),
    );
    await demo.completeRegistration(password: 'river stone lamp');
    // After Apple or Google there is none.
    await demo.completeRegistration();
  });
}
