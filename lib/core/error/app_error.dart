import 'package:flutter/foundation.dart';

/// 领域错误模型（`docs/architecture-spec.md` §6.3）。
///
/// 约定：
/// - 数据层只抛 [AppException]（内含 [AppError]），不把 Dio / sqflite 的异常泄漏给 UI。
/// - UI 通过 `AsyncValue.error` 拿到错误后，只用 [AppError.userMessage] 展示，
///   技术细节写入日志（不含 API Key）。
@immutable
sealed class AppError {
  const AppError({this.cause, this.requestId});

  /// 原始异常，仅用于日志。
  final Object? cause;

  /// 服务端 `request_id`，便于与后端对齐排查。
  final String? requestId;

  /// 面向用户的中文提示。
  String get userMessage;

  /// 是否值得自动重试。
  bool get retryable;
}

/// 网络不可达、超时、5xx。
final class NetworkError extends AppError {
  const NetworkError({super.cause, super.requestId, this.isTimeout = false});

  final bool isTimeout;

  @override
  String get userMessage => isTimeout ? '请求超时，请检查网络后重试' : '网络异常，请稍后重试';

  @override
  bool get retryable => true;
}

/// 设备离线（connectivity 判定）。
final class OfflineError extends AppError {
  const OfflineError({super.cause});

  @override
  String get userMessage => '当前无网络连接，展示的是本地缓存数据';

  @override
  bool get retryable => true;
}

/// API Key 缺失 / 无效（业务码或 401/403）。
final class AuthError extends AppError {
  const AuthError({super.cause, super.requestId, this.code});

  final int? code;

  @override
  String get userMessage => 'API Key 无效或未配置，请到设置页重新填写';

  @override
  bool get retryable => false;
}

/// 限流（HTTP 429 或服务端限流码）。
final class RateLimitError extends AppError {
  const RateLimitError({super.cause, super.requestId, this.retryAfter});

  final Duration? retryAfter;

  @override
  String get userMessage => '请求过于频繁，请稍后再试';

  @override
  bool get retryable => true;
}

/// 服务端业务错误信封（`code != 0`）。
final class BusinessError extends AppError {
  const BusinessError({
    required this.code,
    required this.message,
    super.requestId,
    super.cause,
    this.retryableValue = false,
  });

  final int code;
  final String message;
  final bool retryableValue;

  @override
  String get userMessage => message.isEmpty ? '服务返回异常（$code）' : message;

  @override
  bool get retryable => retryableValue;
}

/// 数据为空但业务上允许（展示空态而非错误）。
final class EmptyDataError extends AppError {
  const EmptyDataError({super.requestId});

  @override
  String get userMessage => '暂无数据';

  @override
  bool get retryable => false;
}

/// 本地存储（SQLite / 文件 / 安全存储）失败。
final class StorageError extends AppError {
  const StorageError({super.cause, required this.message});

  final String message;

  @override
  String get userMessage => '本地数据读写失败：$message';

  @override
  bool get retryable => false;
}

/// 未归类异常。
final class UnknownError extends AppError {
  const UnknownError({super.cause, super.requestId, this.message});

  final String? message;

  @override
  String get userMessage => '发生未知错误，请稍后重试';

  @override
  bool get retryable => false;
}

/// 统一异常包装，用于在分层边界传递 [AppError]。
class AppException implements Exception {
  const AppException(this.error, [this.stackTrace]);

  final AppError error;
  final StackTrace? stackTrace;

  @override
  String toString() =>
      'AppException(${error.runtimeType}: ${error.userMessage})';
}
