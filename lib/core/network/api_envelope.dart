import 'dart:convert';

import '../error/app_error.dart';
import '../../l10n/l10n.dart';
import 'rate_limit.dart';

/// 已知业务错误码（`docs/api-contract.md` §1.2）。
abstract final class ApiErrorCodes {
  /// 缺少必需参数（如 start/end）。
  static const int missingParam = 1001;

  /// 时间窗口超过 10 年，或 asset_type 非法。
  static const int invalidWindowOrAssetType = 1003;

  /// 批量接口所有目标均无有效数据。
  static const int batchNoData = 3001;

  /// 批量接口去重后仅一个目标且类型不支持。
  static const int batchSingleUnsupported = 3004;
}

/// 响应信封：`{code, message, request_id, data}`。
///
/// 业务错误通常返回 HTTP 200，但秒/日限额触发时上游返回 HTTP 429 + `code=4001`。
class ApiEnvelope<T> {
  const ApiEnvelope({
    required this.code,
    required this.message,
    required this.requestId,
    required this.data,
  });

  final int code;
  final String message;
  final String? requestId;
  final T? data;

  bool get isSuccess => code == 0;

  /// 解析信封并把 `data` 交给 [decode]。
  ///
  /// 失败时抛出 [AppException]：
  /// - JSON 结构非法 → [NetworkError]
  /// - `code != 0` → [BusinessError]（`4001`/历史 `429` 映射为 [RateLimitError]）
  static ApiEnvelope<T> parse<T>(
    Object? payload,
    T Function(Object? data) decode, {
    bool allowEmptyData = false,
  }) {
    if (payload is String) {
      try {
        payload = jsonDecode(payload);
      } on FormatException catch (e) {
        throw AppException(NetworkError(cause: e));
      }
    }
    if (payload is! Map<String, dynamic>) {
      throw const AppException(NetworkError(), StackTrace.empty);
    }

    final code = (payload['code'] as num?)?.toInt() ?? -1;
    final message = payload['message'] as String? ?? '';
    final requestId = payload['request_id'] as String?;
    final rawData = payload['data'];

    if (code != 0) {
      // 2003 = 服务端判定 Key 无效/被吊销（HTTP 仍 200，见 2026-12-04 探针记录）。
      // 必须映射成 AuthError，UI 才会给「检查 API Key」入口，而不是当成普通业务错误。
      final isRateLimited = code == 4001 || code == 429;
      final error = code == 2003
          ? AuthError(requestId: requestId, code: code)
          : isRateLimited
          ? RateLimitError(
              requestId: requestId,
              dailyLimited: isDailyLimitedMessage(message),
            )
          : BusinessError(
              code: code,
              message: message,
              requestId: requestId,
              retryableValue: code >= 5000,
            );
      throw AppException(error);
    }

    if (rawData == null && !allowEmptyData) {
      throw AppException(EmptyDataError(requestId: requestId));
    }

    try {
      return ApiEnvelope<T>(
        code: code,
        message: message,
        requestId: requestId,
        data: rawData == null ? null : decode(rawData),
      );
    } on AppException {
      rethrow;
    } catch (e, s) {
      throw AppException(
        BusinessError(
          code: code,
          message: L10n.current.coreInfraDataParseFailed,
          requestId: requestId,
          cause: e,
        ),
        s,
      );
    }
  }
}
