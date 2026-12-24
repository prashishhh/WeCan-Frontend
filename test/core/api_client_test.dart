import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:we_can/core/config/app_config.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/logging/app_logger.dart';
import 'package:we_can/core/network/api_client.dart';
import 'package:we_can/core/network/dio_provider.dart';
import 'package:we_can/core/network/interceptors/safe_logging_interceptor.dart';

class StubAdapter implements HttpClientAdapter {
  bool closed = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<Object?>? cancelFuture,
  ) async {
    return ResponseBody.fromString(
      '{"value":1}',
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) => closed = true;
}

class RecordingLogger extends AppLogger {
  RecordingLogger() : super(enabled: true);
  final events = <String>[];

  @override
  void event(String name, {int? statusCode}) => events.add('$name:$statusCode');
}

void main() {
  test('request logs omit credentials, identifiers and payloads', () async {
    final logger = RecordingLogger();
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.invalid/'));
    dio.httpClientAdapter = StubAdapter();
    dio.interceptors.add(SafeLoggingInterceptor(logger));
    await dio.post<Object?>(
      'private-user?token=secret',
      data: {'password': 'secret'},
      options: Options(headers: {'Authorization': 'Bearer secret'}),
    );
    expect(logger.events, ['http.request:null', 'http.response:200']);
    dio.close();
  });

  test('Dio exceptions map without carrying sensitive transport details', () {
    final request = RequestOptions(path: '/secret');
    expect(
      mapDioException(
        DioException(
          requestOptions: request,
          type: DioExceptionType.connectionTimeout,
        ),
      ).failure,
      AppFailure.timeout,
    );
    expect(
      mapDioException(
        DioException(
          requestOptions: request,
          type: DioExceptionType.connectionError,
        ),
      ).failure,
      AppFailure.networkUnavailable,
    );
    expect(
      mapDioException(
        DioException(requestOptions: request, type: DioExceptionType.cancel),
      ).failure,
      AppFailure.cancelled,
    );
    for (final entry in {
      401: AppFailure.unauthorized,
      403: AppFailure.forbidden,
      404: AppFailure.notFound,
      422: AppFailure.validation,
      429: AppFailure.rateLimited,
      503: AppFailure.server,
    }.entries) {
      final failure = mapDioException(
        DioException(
          requestOptions: request,
          type: DioExceptionType.badResponse,
          response: Response<Object?>(
            requestOptions: request,
            statusCode: entry.key,
          ),
        ),
      );
      expect(failure.failure, entry.value);
      expect(failure.statusCode, entry.key);
      expect(failure.toString(), isNot(contains('secret')));
    }
  });

  test('container injects client; JSON request uses a test adapter', () async {
    final container = ProviderContainer(
      overrides: [appConfigProvider.overrideWithValue(AppConfig.fromValues())],
    );
    final adapter = StubAdapter();
    container.read(dioProvider).httpClientAdapter = adapter;
    final client = container.read(apiClientProvider);
    expect(await client.request<Map<String, Object?>>('health'), {'value': 1});
    await expectLater(
      client.request<Object?>('https://other.test/'),
      throwsArgumentError,
    );
    await expectLater(
      client.request<Object?>('../outside'),
      throwsArgumentError,
    );
    final token = CancelToken()..cancel();
    await expectLater(
      client.request<Object?>('health', cancelToken: token),
      throwsA(
        isA<AppException>().having(
          (e) => e.failure,
          'failure',
          AppFailure.cancelled,
        ),
      ),
    );
    container.dispose();
    expect(adapter.closed, isTrue);
  });
}
