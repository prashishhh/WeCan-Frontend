import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/core/config/app_config.dart';
import 'package:we_can/core/logging/app_logger.dart';
import 'package:we_can/core/network/interceptors/safe_logging_interceptor.dart';

/// Supplies the HTTP client: JSON only, fixed timeouts, no redirects, and
/// logging that leaves out personal data.
final dioProvider = Provider<Dio>((ref) {
  final config = ref.watch(appConfigProvider);
  final dio = Dio(
    BaseOptions(
      baseUrl: config.apiBaseUrl.toString(),
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
      sendTimeout: const Duration(seconds: 30),
      contentType: Headers.jsonContentType,
      responseType: ResponseType.json,
      headers: const {'Accept': 'application/json'},
      followRedirects: false,
    ),
  );
  if (kDebugMode && config.loggingEnabled) {
    dio.interceptors.add(SafeLoggingInterceptor(ref.watch(appLoggerProvider)));
  }
  ref.onDispose(() => dio.close(force: true));
  return dio;
});
