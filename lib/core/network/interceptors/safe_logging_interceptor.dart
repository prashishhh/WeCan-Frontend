import 'package:dio/dio.dart';
import 'package:we_can/core/logging/app_logger.dart';

/// Redacts by omission: no headers, URLs, query parameters or bodies are logged.
final class SafeLoggingInterceptor extends Interceptor {
  SafeLoggingInterceptor(this._logger);
  final AppLogger _logger;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    _logger.event('http.request');
    handler.next(options);
  }

  @override
  void onResponse(
    Response<Object?> response,
    ResponseInterceptorHandler handler,
  ) {
    _logger.event('http.response', statusCode: response.statusCode);
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    _logger.event('http.failure', statusCode: err.response?.statusCode);
    handler.next(err);
  }
}
