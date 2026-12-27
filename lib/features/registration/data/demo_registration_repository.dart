import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/registration/domain/code_delivery.dart';
import 'package:we_can/features/registration/domain/code_verification.dart';
import 'package:we_can/features/registration/domain/password_rules.dart';
import 'package:we_can/features/registration/domain/personal_details.dart';
import 'package:we_can/features/registration/domain/provider_handoff.dart';
import 'package:we_can/features/registration/domain/registration_channel.dart';
import 'package:we_can/features/registration/domain/registration_document.dart';
import 'package:we_can/features/registration/domain/registration_progress.dart';
import 'package:we_can/features/registration/domain/registration_repository.dart';
import 'package:we_can/features/registration/domain/username_availability.dart';
import 'package:we_can/features/registration/domain/username_rules.dart';

/// Stands in for the backend in debug or profile builds started with
/// `--dart-define=DEMO_REGISTRATION=true`, so the sign-up screens can be
/// tried on a phone or in a browser without a running server.
///
/// Nothing leaves the device and nothing is stored. Codes:
/// `123456` verifies, `000000` answers "account exists", and any other
/// code is wrong. A new code can be requested after 30 seconds.
///
/// The agreements link to [termsUrl] and [privacyUrl]. The password
/// `password123456789` is refused as too common.
///
/// The usernames in [takenUsernames] are taken; every other valid name is
/// free. The username [reviewedUsername] makes the server hold the finished
/// sign-up for the team. Suggestions come from the full name saved in About
/// you.
///
/// Verifying the same number or email again continues its sign-up where it
/// stopped. Drafts are kept in memory only, until the app closes.
final class DemoRegistrationRepository implements RegistrationRepository {
  DemoRegistrationRepository({
    required this.termsUrl,
    required this.privacyUrl,
  });

  /// Pages the demo agreements link to, normally the app's configured
  /// legal pages.
  final Uri termsUrl;
  final Uri privacyUrl;

  static const _delay = Duration(milliseconds: 600);

  /// Used for suggestions until a full name is saved.
  static const defaultFullName = 'Alex Morgan';

  /// Display names the demo refuses, like the server's banned words.
  static const refusedDisplayNames = {'wecan', 'admin'};

  /// Unfinished sign-ups by registration id, and the one in use.
  final _drafts = <String, _DemoDraft>{};
  _DemoDraft _draft = _DemoDraft();

  /// Usernames the demo reports as taken.
  static const takenUsernames = {'taken', 'admin', 'wecan'};

  /// The username whose sign-up the team has to look at first.
  static const reviewedUsername = 'review';

  @override
  Future<CodeDelivery> start({
    required String destination,
    required RegistrationChannel channel,
    required String idempotencyKey,
  }) async {
    await Future<void>.delayed(_delay);
    return _delivery(destination, channel);
  }

  @override
  Future<CodeVerification> verifyCode({
    required String registrationId,
    required String code,
  }) async {
    await Future<void>.delayed(_delay);
    return switch (code) {
      '123456' => _open(registrationId),
      '000000' => const AccountAlreadyExists(),
      _ => throw const AppException(
        AppFailure.validation,
        statusCode: 400,
        code: 'invalid_or_expired_code',
      ),
    };
  }

  CodeVerified _open(String registrationId) {
    final resumed = _drafts.containsKey(registrationId);
    _draft = _drafts.putIfAbsent(registrationId, _DemoDraft.new);
    return CodeVerified(nextStep: _draft.nextStep, resumed: resumed);
  }

  @override
  Future<String> redeemProviderHandoff(ProviderHandoff handoff) async {
    await Future<void>.delayed(_delay);
    _draft = _DemoDraft();
    return _draft.nextStep;
  }

  @override
  Future<CodeDelivery> resendCode({
    required String registrationId,
    required String idempotencyKey,
  }) async {
    await Future<void>.delayed(_delay);
    final channel = registrationId.startsWith('demo-email')
        ? RegistrationChannel.email
        : RegistrationChannel.whatsApp;
    return CodeDelivery(
      registrationId: registrationId,
      maskedDestination: registrationId.substring(
        registrationId.indexOf(':') + 1,
      ),
      channel: channel,
      codeLifetime: const Duration(minutes: 5),
      resendAfter: const Duration(seconds: 30),
    );
  }

  static CodeDelivery _delivery(
    String destination,
    RegistrationChannel channel,
  ) {
    final masked = _mask(destination, channel);
    return CodeDelivery(
      registrationId:
          '${channel == RegistrationChannel.email ? 'demo-email' : 'demo-phone'}:$masked',
      maskedDestination: masked,
      channel: channel,
      codeLifetime: const Duration(minutes: 5),
      resendAfter: const Duration(seconds: 30),
    );
  }

  /// Hides most characters, roughly as the backend does.
  static String _mask(String destination, RegistrationChannel channel) {
    if (channel == RegistrationChannel.email) {
      final at = destination.indexOf('@');
      if (at < 1) return destination;
      return '${destination[0]}•••${destination.substring(at)}';
    }
    if (destination.length < 7) return destination;
    final end = destination.substring(destination.length - 3);
    return '${destination.substring(0, 4)}•••••$end';
  }

  @override
  Future<String> savePersonalDetails(PersonalDetails details) async {
    await Future<void>.delayed(_delay);
    if (refusedDisplayNames.contains(details.displayName.toLowerCase())) {
      throw const AppException(
        AppFailure.validation,
        statusCode: 400,
        code: 'name_not_allowed',
      );
    }
    _draft.details = details;
    return _draft.nextStep;
  }

  @override
  Future<List<String>> suggestUsernames() async {
    await Future<void>.delayed(_delay);
    final parts = (_draft.details?.fullName ?? defaultFullName)
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .map((part) => part.replaceAll(RegExp('[^a-z0-9]'), ''))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) parts.add('friend');
    final first = parts.first;
    final last = parts.last;
    final candidates = <String>{
      parts.join(),
      if (parts.length > 1) parts.join('.'),
      '${parts.join('_')}7',
      if (parts.length > 1) '$first.${last[0]}' else '$first.wc',
    };
    return [
      for (final name in candidates)
        if (UsernameRules.check(name) == null) name,
    ];
  }

  @override
  Future<UsernameAvailability> checkUsername(
    String username, {
    Future<void>? cancel,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (UsernameRules.check(username) != null) {
      return UsernameAvailability.notAllowed;
    }
    return takenUsernames.contains(username)
        ? UsernameAvailability.taken
        : UsernameAvailability.available;
  }

  @override
  Future<String> saveUsername(String username) async {
    await Future<void>.delayed(_delay);
    if (takenUsernames.contains(username)) {
      throw const AppException(
        AppFailure.unexpected,
        statusCode: 409,
        code: 'username_unavailable',
      );
    }
    _draft.username = username;
    return 'consents';
  }

  @override
  Future<RegistrationProgress> progress() async {
    await Future<void>.delayed(_delay);
    return RegistrationProgress(
      nextStep: _draft.nextStep,
      details: _draft.details,
      username: _draft.username,
      documents: _documents,
    );
  }

  List<RegistrationDocument> get _documents => [
    RegistrationDocument(
      id: 'demo-terms',
      type: DocumentType.terms,
      version: '1',
      url: termsUrl,
      requiredAction: ConsentAction.accept,
    ),
    RegistrationDocument(
      id: 'demo-privacy',
      type: DocumentType.privacy,
      version: '1',
      url: privacyUrl,
      requiredAction: ConsentAction.acknowledge,
    ),
    RegistrationDocument(
      id: 'demo-marketing',
      type: DocumentType.marketing,
      version: '1',
      url: privacyUrl,
    ),
  ];

  @override
  Future<String> saveConsents(List<ConsentDecision> decisions) async {
    await Future<void>.delayed(_delay);
    return 'complete';
  }

  @override
  Future<void> completeRegistration({String? password}) async {
    await Future<void>.delayed(_delay);
    if (password != null) _checkPassword(password);
    if (_draft.username == reviewedUsername) {
      throw AppException(
        AppFailure.unexpected,
        statusCode: 409,
        code: 'review_required',
        reviewStatus: _draft.reviewAsked ? 'waiting' : 'none',
      );
    }
    _drafts.removeWhere((_, draft) => identical(draft, _draft));
    _draft = _DemoDraft();
  }

  @override
  Future<void> requestReview(String explanation) async {
    await Future<void>.delayed(_delay);
    _draft.reviewAsked = true;
  }

  static void _checkPassword(String password) {
    if (!PasswordRules.hasValidLength(password)) {
      throw const AppException(
        AppFailure.validation,
        statusCode: 400,
        code: 'password_too_short',
      );
    }
    if (password == 'password123456789') {
      throw const AppException(
        AppFailure.validation,
        statusCode: 400,
        code: 'password_blocked',
      );
    }
  }
}

/// One unfinished demo sign-up.
final class _DemoDraft {
  PersonalDetails? details;
  String? username;
  bool reviewAsked = false;

  String get nextStep => details == null
      ? 'personalDetails'
      : username == null
      ? 'username'
      : 'consents';
}
