import 'dart:convert';

/// 上游限流提示值（`code=4001` / HTTP 429，见 API 文档「调用频率与限流」）。
const String rateLimitedMessage = 'rate_limited';
const String dailyLimitedMessage = 'daily_limited';

/// 秒限额：可退避重试；日限额：今日额度已尽，不应再自动重试。
bool isDailyLimitedMessage(Object? message) =>
    message is String && message.trim().toLowerCase() == dailyLimitedMessage;

/// 从错误响应体（Map 或 JSON 字符串）读取业务信封的 `message`。
String? messageFromPayload(Object? payload) {
  if (payload is Map) {
    final message = payload['message'];
    return message is String ? message : null;
  }
  if (payload is String && payload.isNotEmpty) {
    try {
      final decoded = jsonDecode(payload);
      if (decoded is Map) {
        final message = decoded['message'];
        return message is String ? message : null;
      }
    } on FormatException {
      return null;
    }
  }
  return null;
}

bool isDailyLimitedPayload(Object? payload) =>
    isDailyLimitedMessage(messageFromPayload(payload));
