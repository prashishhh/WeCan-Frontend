import 'package:we_can/core/errors/app_failure.dart';

/// Infrastructure failure; presentation maps [failure] to localized feedback.
/// Never carries server payloads, tokens, URLs or end-user text.
final class AppException implements Exception {
  const AppException(
    this.failure, {
    this.statusCode,
    this.code,
    this.retryAfter,
  });

  final AppFailure failure;
  final int? statusCode;

  /// The backend's stable error code, such as `password_too_short`. Null when
  /// the response had none. Used to choose a message, never shown as text.
  final String? code;

  /// How long the server asked the app to wait, from a `Retry-After`
  /// header in seconds. Null when the response did not say.
  final Duration? retryAfter;

  @override
  String toString() =>
      'AppException(${failure.name}, status: $statusCode, code: $code, '
      'retryAfter: ${retryAfter?.inSeconds})';
}
