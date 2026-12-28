import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/network/dio_provider.dart';

/// Supplies the client that feature data sources use to call the backend.
final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(ref.watch(dioProvider));
});

/// Transport boundary for future data sources. Does not assume a JSON envelope.
final class ApiClient {
  const ApiClient(this._dio);
  final Dio _dio;

  Future<T?> request<T>(
    String path, {
    String method = 'GET',
    Object? data,
    Map<String, Object?>? queryParameters,
    Map<String, String>? headers,
    CancelToken? cancelToken,
  }) async {
    final uri = Uri.parse(path);
    if (uri.hasScheme ||
        uri.hasAuthority ||
        path.startsWith('/') ||
        uri.pathSegments.contains('..') ||
        path.contains('\\')) {
      throw ArgumentError.value(path, 'path', 'Use an API-relative path.');
    }
    try {
      final response = await _dio.request<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        cancelToken: cancelToken,
        options: Options(method: method, headers: headers),
      );
      return response.data;
    } on DioException catch (error, stackTrace) {
      Error.throwWithStackTrace(mapDioException(error), stackTrace);
    }
  }
}

/// Translates a transport failure into an [AppException] that carries no
/// response body, credentials or server messages.
AppException mapDioException(DioException error) {
  final status = error.response?.statusCode;
  final failure = switch (error.type) {
    DioExceptionType.connectionTimeout ||
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout => AppFailure.timeout,
    DioExceptionType.connectionError => AppFailure.networkUnavailable,
    DioExceptionType.cancel => AppFailure.cancelled,
    DioExceptionType.badResponse => switch (status) {
      401 => AppFailure.unauthorized,
      403 => AppFailure.forbidden,
      404 => AppFailure.notFound,
      400 || 422 => AppFailure.validation,
      429 => AppFailure.rateLimited,
      final int code when code >= 500 && code <= 599 => AppFailure.server,
      _ => AppFailure.unexpected,
    },
    _ => AppFailure.unexpected,
  };
  return AppException(
    failure,
    statusCode: status,
    code: _identifier(error.response?.data, 'code'),
    field: _identifier(error.response?.data, 'field', format: _fieldFormat),
    reviewStatus: _identifier(error.response?.data, 'reviewStatus'),
    retryAfter: _retryAfter(error.response?.headers.value('retry-after')),
  );
}

/// Reads a `Retry-After` header given in whole seconds. The HTTP-date form
/// and absurd values are ignored, and the wait is capped at one hour.
Duration? _retryAfter(String? value) {
  final seconds = value == null ? null : int.tryParse(value.trim());
  if (seconds == null || seconds < 0) return null;
  return Duration(seconds: seconds.clamp(0, 3600));
}

final _codeFormat = RegExp(r'^[a-z][a-z0-9_]{0,63}$');
final _fieldFormat = RegExp(r'^[a-z][A-Za-z0-9]{0,63}$');

/// Reads [field] from a Problem Details body. Anything that is not a plain
/// identifier is dropped, so no server text or personal data gets through.
String? _identifier(Object? body, String field, {RegExp? format}) {
  final value = body is Map ? body[field] : null;
  return value is String && (format ?? _codeFormat).hasMatch(value)
      ? value
      : null;
}
