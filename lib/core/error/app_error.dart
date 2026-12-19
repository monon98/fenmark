import 'package:flutter/foundation.dart';

import '../../l10n/l10n.dart';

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
  String get userMessage => isTimeout
      ? L10n.current.coreInfraErrorTimeout
      : L10n.current.commonNetworkError;

  @override
  bool get retryable => true;
}

/// 设备离线（connectivity 判定）。
final class OfflineError extends AppError {
  const OfflineError({super.cause});

  @override
  String get userMessage => L10n.current.coreInfraErrorOffline;

  @override
  bool get retryable => true;
}

/// API Key 缺失 / 无效（业务码或 401/403）。
final class AuthError extends AppError {
  const AuthError({super.cause, super.requestId, this.code});

  final int? code;

  @override
  String get userMessage => L10n.current.coreInfraErrorAuth;

  @override
  bool get retryable => false;
}

/// 限流（HTTP 429 或服务端限流码）。
final class RateLimitError extends AppError {
  const RateLimitError({
    super.cause,
    super.requestId,
    this.retryAfter,
    this.dailyLimited = false,
  });

  final Duration? retryAfter;

  /// 上游 `message=daily_limited`：今日额度已用完，次日再试，不自动重试。
  final bool dailyLimited;

  @override
  String get userMessage => dailyLimited
      ? L10n.current.coreInfraErrorDailyLimit
      : L10n.current.coreInfraErrorRateLimit;

  @override
  bool get retryable => !dailyLimited;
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
  String get userMessage =>
      message.isEmpty ? L10n.current.coreInfraErrorServer(code) : message;

  @override
  bool get retryable => retryableValue;
}

/// 数据为空但业务上允许（展示空态而非错误）。
final class EmptyDataError extends AppError {
  const EmptyDataError({super.requestId});

  @override
  String get userMessage => L10n.current.commonNoData;

  @override
  bool get retryable => false;
}

/// 本地存储（SQLite / 文件 / 安全存储）失败。
final class StorageError extends AppError {
  const StorageError({super.cause, required this.message});

  final String message;

  @override
  String get userMessage => L10n.current.coreInfraErrorStorage(message);

  @override
  bool get retryable => false;
}

/// 未归类异常。
final class UnknownError extends AppError {
  const UnknownError({super.cause, super.requestId, this.message});

  final String? message;

  @override
  String get userMessage => L10n.current.coreInfraErrorUnknown;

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
