import 'package:we_can/core/errors/app_failure.dart';

/// Infrastructure failure; presentation maps [failure] to localized feedback.
/// Never carries server payloads, tokens, URLs or end-user text.
final class AppException implements Exception {
  const AppException(this.failure, {this.statusCode});

  final AppFailure failure;
  final int? statusCode;

  @override
  String toString() => 'AppException(${failure.name}, status: $statusCode)';
}
