import 'package:we_can/core/errors/app_failure.dart';

/// Infrastructure failure; presentation maps [failure] to localized feedback.
/// Never carries server payloads, tokens, URLs or end-user text.
final class AppException implements Exception {
  const AppException(this.failure, {this.statusCode, this.code});

  final AppFailure failure;
  final int? statusCode;

  /// The backend's stable error code, such as `password_too_short`. Null when
  /// the response had none. Used to choose a message, never shown as text.
  final String? code;

  @override
  String toString() =>
      'AppException(${failure.name}, status: $statusCode, code: $code)';
}
