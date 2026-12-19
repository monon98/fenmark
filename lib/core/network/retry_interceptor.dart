import 'dart:math';

import 'package:dio/dio.dart';

import '../config/app_config.dart';
import 'rate_limit.dart';

/// 指数退避重试拦截器（`docs/api-contract.md` §1.5）。
///
/// - 仅重试网络类错误（超时 / 连接失败 / 5xx）与秒限流（429 `rate_limited`）。
/// - 429 `daily_limited` 不重试；其他 429 提示按限流退避重试。
/// - 业务错误（HTTP 200 + code != 0）不重试，交由 [ApiEnvelope.parse] 处理。
class RetryInterceptor extends Interceptor {
  RetryInterceptor(this._dio, {Random? random}) : _random = random ?? Random();

  final Dio _dio;
  final Random _random;

  static const String _retryCountKey = 'retryCount';

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final attempt = (options.extra[_retryCountKey] as int?) ?? 0;

    final isRateLimited = err.response?.statusCode == 429;
    final maxAttempts = isRateLimited
        ? AppConfig.maxRateLimitRetries
        : AppConfig.maxRetries;

    if (!_shouldRetry(err) || attempt >= maxAttempts) {
      handler.next(err);
      return;
    }

    final delay = _delayFor(attempt, err.response?.headers);
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }

    options.extra[_retryCountKey] = attempt + 1;
    try {
      final response = await _dio.fetch<dynamic>(options);
      handler.resolve(response);
    } on DioException catch (e) {
      handler.next(e);
    }
  }

  bool _shouldRetry(DioException err) {
    switch (err.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
      case DioExceptionType.connectionError:
        return true;
      case DioExceptionType.badResponse:
        final status = err.response?.statusCode ?? 0;
        if (status == 429) {
          // rate_limited：退避重试；daily_limited：今日额度已尽，停止自动重试。
          return !isDailyLimitedPayload(err.response?.data);
        }
        return status >= 500;
      case DioExceptionType.cancel:
      case DioExceptionType.badCertificate:
      case DioExceptionType.unknown:
        return false;
    }
  }

  Duration _delayFor(int attempt, Headers? headers) {
    final retryAfter = headers?.value('retry-after');
    if (retryAfter != null) {
      final seconds = int.tryParse(retryAfter);
      if (seconds != null) {
        return Duration(seconds: seconds);
      }
    }
    final base =
        AppConfig.retryBaseDelay.inMilliseconds * pow(2, attempt).toInt();
    final jitter = _random.nextInt(base ~/ 2 + 1);
    return Duration(milliseconds: base + jitter);
  }
}
