import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';

/// What to say when leaving did not work: [failed], or null for the general
/// words when the connection or too many tries are the reason.
String? leavingRefusal(AppException refusal, String failed) =>
    switch (refusal.failure) {
      AppFailure.networkUnavailable ||
      AppFailure.timeout ||
      AppFailure.rateLimited => null,
      _ => failed,
    };
