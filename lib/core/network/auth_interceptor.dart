import 'package:dio/dio.dart';

import '../config/app_config.dart';

/// 注入 API Key 的拦截器。
///
/// - Key 从 [tokenProvider] 异步读取（安全存储），不缓存明文到日志。
/// - `docs/api-contract.md` §0：Header 名固定 `X-api-key`。
class AuthInterceptor extends Interceptor {
  AuthInterceptor({required this.tokenProvider});

  final Future<String?> Function() tokenProvider;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (options.extra['skipAuth'] == true) {
      handler.next(options);
      return;
    }
    try {
      final key = await tokenProvider();
      if (key != null && key.isNotEmpty) {
        options.headers[AppConfig.apiKeyHeader] = key;
      }
      handler.next(options);
    } catch (e, s) {
      handler.reject(
        DioException(
          requestOptions: options,
          error: e,
          stackTrace: s,
          type: DioExceptionType.unknown,
        ),
      );
    }
  }
}

/// 统一请求头（`Accept`、`User-Agent`、请求追踪）。
class DefaultHeadersInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.headers.putIfAbsent('Accept', () => 'application/json');
    options.headers.putIfAbsent(
      'User-Agent',
      () => 'FinPulse/${AppConfig.appVersion} (flutter)',
    );
    handler.next(options);
  }
}
