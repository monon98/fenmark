import 'dart:math';

import 'package:dio/dio.dart';
import 'package:fenmark/core/config/app_config.dart';
import 'package:fenmark/core/network/auth_interceptor.dart';
import 'package:fenmark/core/network/retry_interceptor.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/stub_adapter.dart';

void main() {
  group('AuthInterceptor', () {
    test('注入 X-api-key；skipAuth 时不注入', () async {
      final interceptor = AuthInterceptor(tokenProvider: () async => 'secret');
      Future<RequestOptions> run({bool skip = false}) async {
        final options = RequestOptions(
          path: '/x',
          extra: {if (skip) 'skipAuth': true},
        );
        await interceptor.onRequest(options, RequestInterceptorHandler());
        return options;
      }

      expect((await run()).headers[AppConfig.apiKeyHeader], 'secret');
      expect((await run(skip: true)).headers, isEmpty);
    });

    test('tokenProvider 抛错 → 拒绝请求', () async {
      final interceptor = AuthInterceptor(
        tokenProvider: () async => throw StateError('keychain'),
      );
      final completer = <DioException>[];
      final handler = _RecordingHandler(onReject: completer.add);

      await interceptor.onRequest(RequestOptions(path: '/x'), handler);
      expect(completer.single.type, DioExceptionType.unknown);
      expect(completer.single.error, isA<StateError>());
    });
  });

  test('DefaultHeadersInterceptor 补齐 Accept / User-Agent', () {
    final options = RequestOptions(path: '/x');
    DefaultHeadersInterceptor().onRequest(options, RequestInterceptorHandler());
    expect(options.headers['Accept'], 'application/json');
    expect(
      options.headers['User-Agent'],
      contains('Fenmark/${AppConfig.appVersion}'),
    );
  });

  group('RetryInterceptor', () {
    test('5xx 重试一次后成功', () async {
      var calls = 0;
      final adapter = StubAdapter((_) async {
        calls++;
        return ResponseBody.fromString(
          '{"code":0,"message":"ok","request_id":"r","data":{}}',
          calls == 1 ? 503 : 200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });
      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com'))
        ..httpClientAdapter = adapter;
      dio.interceptors.add(RetryInterceptor(dio, random: Random(1)));

      final response = await dio.get<Object?>('/x');
      expect(calls, 2);
      expect(response.statusCode, 200);
    });

    test('400 与 429 之外不重试', () async {
      var calls = 0;
      final adapter = StubAdapter((_) async {
        calls++;
        return ResponseBody.fromString(
          '{}',
          400,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });
      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com'))
        ..httpClientAdapter = adapter;
      dio.interceptors.add(RetryInterceptor(dio, random: Random(1)));

      await expectLater(dio.get<Object?>('/x'), throwsA(isA<DioException>()));
      expect(calls, 1);
    });

    test('429 rate_limited 退避重试后成功', () async {
      var calls = 0;
      final adapter = StubAdapter((_) async {
        calls++;
        return ResponseBody.fromString(
          calls == 1
              ? '{"code":4001,"message":"rate_limited"}'
              : '{"code":0,"message":"ok","data":{}}',
          calls == 1 ? 429 : 200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
            if (calls == 1) 'retry-after': ['0'],
          },
        );
      });
      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com'))
        ..httpClientAdapter = adapter;
      dio.interceptors.add(RetryInterceptor(dio, random: Random(1)));

      final response = await dio.get<Object?>('/x');
      expect(calls, 2);
      expect(response.statusCode, 200);
    });

    test('429 daily_limited 停止自动重试', () async {
      var calls = 0;
      final adapter = StubAdapter((_) async {
        calls++;
        return ResponseBody.fromString(
          '{"code":4001,"message":"daily_limited"}',
          429,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });
      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com'))
        ..httpClientAdapter = adapter;
      dio.interceptors.add(RetryInterceptor(dio, random: Random(1)));

      await expectLater(dio.get<Object?>('/x'), throwsA(isA<DioException>()));
      expect(calls, 1);
    });
  });
}

class _RecordingHandler extends RequestInterceptorHandler {
  _RecordingHandler({required this.onReject});

  final void Function(DioException) onReject;

  @override
  void reject(
    DioException error, [
    bool callFollowingErrorInterceptor = false,
  ]) {
    onReject(error);
  }
}
