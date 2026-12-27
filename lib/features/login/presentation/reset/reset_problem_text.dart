import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/features/login/presentation/reset/password_reset_controller.dart';

/// The message shown for each reset problem.
extension ResetProblemText on ResetProblem {
  String message(AppLocalizations strings) => switch (this) {
    ResetProblem.invalidLogin => strings.resetInvalidLogin,
    ResetProblem.deliveryUnavailable => strings.resetDeliveryUnavailable,
    ResetProblem.wrongCode => strings.resetWrongCode,
    ResetProblem.codeExpired => strings.codeExpired,
    ResetProblem.passwordLength => strings.passwordLength,
    ResetProblem.passwordTooCommon => strings.resetPasswordTooCommon,
    ResetProblem.resetExpired => strings.resetExpired,
    ResetProblem.tooManyRequests => strings.tooManyAttempts,
    ResetProblem.connection => strings.connectionProblem,
  };
}
