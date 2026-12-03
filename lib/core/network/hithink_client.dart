import 'dart:async';

import 'package:dio/dio.dart';

import '../config/app_config.dart';
import '../error/app_error.dart';
import '../models/instrument.dart';
import '../models/kline.dart';
import '../models/quote.dart';
import 'api_envelope.dart';

/// 同花顺金融数据服务端点（`docs/api-contract.md` §3）。
abstract final class ApiEndpoints {
  static const String aShareSnapshot = '/api/a-share/prices/snapshot';
  static const String aShareHistorical = '/api/a-share/prices/historical';
  static const String aShareHistoricalBatch =
      '/api/a-share/prices/historical-batch';
  static const String aShareValuations = '/api/a-share/valuations/snapshot';
  static const String indexSnapshot = '/api/a-share-index/prices/snapshot';
  static const String indexHistorical = '/api/a-share-index/prices/historical';
  static const String tickerSearch = '/api/meta/tickers/search';
  static const String tickerList = '/api/meta/tickers/list';
}

/// `X-api-key` 授权失败时的 HTTP 状态码（`docs/api-contract.md` §1.2）。
const int kForbiddenCode = 403;

/// 同花顺金融数据 HTTP 客户端。
///
/// 职责边界：
/// - 只负责「发请求 + 拆信封 + 映射 DTO」，不做缓存、不做业务编排（Repository 负责）。
/// - 所有异常统一转成 [AppException]（携带 [AppError]），UI 只消费 `AppError`。
class HithinkFinanceClient {
  HithinkFinanceClient({required Dio dio}) : _dio = dio;

  final Dio _dio;

  // ---------------------------------------------------------------------------
  // 行情
  // ---------------------------------------------------------------------------

  /// 批量行情快照（A 股，按 [AppConfig.batchCodeLimit] 自动分批；`docs/api-contract.md` §3.1）。
  Future<List<Quote>> fetchQuotes(List<String> thscodes) async {
    if (thscodes.isEmpty) {
      return const <Quote>[];
    }
    return _fetchSnapshotBatch(thscodes, endpoint: ApiEndpoints.aShareSnapshot);
  }

  /// 指数行情快照（大盘卡片，`docs/api-contract.md` §3.5）。
  Future<List<Quote>> fetchIndexQuotes(List<String> thscodes) async {
    if (thscodes.isEmpty) {
      return const <Quote>[];
    }
    return _fetchSnapshotBatch(thscodes, endpoint: ApiEndpoints.indexSnapshot);
  }

  Future<List<Quote>> _fetchSnapshotBatch(
    List<String> thscodes, {
    required String endpoint,
  }) async {
    final quotes = <Quote>[];
    for (final chunk in _chunk(thscodes, AppConfig.batchCodeLimit)) {
      final data = await _getObject(
        endpoint,
        query: {'thscodes': chunk.join(',')},
      );
      final readyAt = _asInt(data['timestamp']);
      for (final item in _asList(data['item'])) {
        final quote = Quote.fromJson(item);
        quotes.add(
          quote.copyWith(
            timestamp: quote.timestamp ?? readyAt,
            cachedAt: DateTime.now().millisecondsSinceEpoch,
          ),
        );
      }
    }
    return quotes;
  }

  /// 单标的日 K 线（`docs/api-contract.md` §3.2：interval 仅支持 `1d`）。
  Future<List<Kline>> fetchHistory(
    String thscode, {
    required DateTime start,
    required DateTime end,
    AdjustType adjust = AdjustType.forward,
  }) async {
    final data = await _getObject(
      ApiEndpoints.aShareHistorical,
      query: {
        'thscode': thscode,
        'interval': KlineInterval.day.wire,
        'start': start.millisecondsSinceEpoch,
        'end': end.millisecondsSinceEpoch,
        'adjust': adjust.wire,
      },
    );
    return _mapBars(
      _asList(data['item']),
      thscode: thscode,
      interval: KlineInterval.day,
      adjust: adjust,
    );
  }

  /// 批量历史 K 线（≤10 个 thscode，支持 1d/1w/1mo，`docs/api-contract.md` §3.3）。
  Future<Map<String, List<Kline>>> fetchHistoryBatch(
    List<String> thscodes, {
    required DateTime start,
    required DateTime end,
    KlineInterval interval = KlineInterval.day,
    AdjustType adjust = AdjustType.forward,
  }) async {
    final result = <String, List<Kline>>{};
    for (final chunk in _chunk(thscodes, AppConfig.batchCodeLimit)) {
      final data = await _getObject(
        ApiEndpoints.aShareHistoricalBatch,
        query: {
          'thscodes': chunk.join(','),
          'interval': interval.wire,
          'start': start.millisecondsSinceEpoch,
          'end': end.millisecondsSinceEpoch,
          'adjust': adjust.wire,
        },
      );
      for (final group in _asList(data['item'])) {
        final code = group['thscode'] as String? ?? '';
        if (code.isEmpty) {
          continue;
        }
        result[code] = _mapBars(
          _asList(group['item'] ?? group['bars']),
          thscode: code,
          interval: interval,
          adjust: adjust,
        );
      }
    }
    return result;
  }

  // ---------------------------------------------------------------------------
  // 元数据
  // ---------------------------------------------------------------------------

  /// 标的检索（名称 / 代码模糊搜索，`docs/api-contract.md` §3.4）。
  Future<List<Instrument>> searchTickers(
    String keyword, {
    int limit = 10,
    List<String>? assetTypes,
    String? exchange,
  }) async {
    final query = keyword.trim();
    if (query.isEmpty) {
      return const <Instrument>[];
    }
    final data = await _getObject(
      ApiEndpoints.tickerSearch,
      query: {
        'q': query,
        'limit': limit.clamp(1, AppConfig.searchLimitMax),
        if (assetTypes != null && assetTypes.isNotEmpty)
          'asset_type': assetTypes.join(','),
        if (exchange != null && exchange.isNotEmpty) 'exchange': exchange,
      },
    );
    final now = DateTime.now().millisecondsSinceEpoch;
    return _asList(data['item'])
        .map((item) => Instrument.fromJson(item).copyWith(updatedAt: now))
        .toList(growable: false);
  }

  // ---------------------------------------------------------------------------
  // 内部工具
  // ---------------------------------------------------------------------------

  /// 发 GET、拆信封、返回 `data` 对象（非对象结构视为空对象）。
  Future<Map<String, dynamic>> _getObject(
    String path, {
    Map<String, dynamic>? query,
  }) async {
    try {
      final response = await _dio.get<Object?>(
        path,
        queryParameters: query,
        options: Options(responseType: ResponseType.json),
      );
      final envelope = ApiEnvelope.parse<Map<String, dynamic>>(
        response.data,
        (raw) => raw is Map<String, dynamic> ? raw : <String, dynamic>{},
        allowEmptyData: true,
      );
      return envelope.data ?? <String, dynamic>{};
    } on DioException catch (e) {
      throw AppException(_mapDioException(e), e.stackTrace);
    } on TimeoutException catch (e) {
      throw AppException(const NetworkError(isTimeout: true), e.stackTrace);
    }
  }

  List<Kline> _mapBars(
    List<Map<String, dynamic>> items, {
    required String thscode,
    required KlineInterval interval,
    required AdjustType adjust,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return items
        .map(
          (item) => Kline.fromJson(item).copyWith(
            thscode: thscode,
            interval: interval,
            adjust: adjust,
            cachedAt: now,
          ),
        )
        .toList(growable: false);
  }

  AppError _mapDioException(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const NetworkError(isTimeout: true);
      case DioExceptionType.connectionError:
        return const OfflineError();
      case DioExceptionType.badCertificate:
        return const UnknownError(message: '证书校验失败');
      case DioExceptionType.cancel:
        return const UnknownError(message: '请求已取消');
      case DioExceptionType.badResponse:
        final status = e.response?.statusCode ?? 0;
        if (status == 401 || status == kForbiddenCode) {
          return AuthError(code: status);
        }
        if (status == 429) {
          return RateLimitError(retryAfter: _retryAfter(e.response));
        }
        if (status >= 500) {
          return const NetworkError();
        }
        return UnknownError(message: '请求失败（HTTP $status）');
      case DioExceptionType.unknown:
        return const OfflineError();
      case DioExceptionType.transformTimeout:
        return const NetworkError(isTimeout: true);
    }
  }

  Duration? _retryAfter(Response<Object?>? response) {
    final raw = response?.headers.value('retry-after');
    final seconds = int.tryParse(raw ?? '');
    return seconds == null ? null : Duration(seconds: seconds);
  }

  static int? _asInt(Object? value) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    return int.tryParse('$value');
  }

  /// 服务端列表字段兼容：`item` 可能是 List，也可能是 `{list: []}` / `{item: []}`。
  static List<Map<String, dynamic>> _asList(Object? raw) {
    if (raw is List) {
      return raw.whereType<Map<String, dynamic>>().toList(growable: false);
    }
    if (raw is Map) {
      for (final key in const ['list', 'item', 'record', 'records']) {
        final nested = raw[key];
        if (nested is List) {
          return nested.whereType<Map<String, dynamic>>().toList(
            growable: false,
          );
        }
      }
    }
    return const <Map<String, dynamic>>[];
  }

  Iterable<List<T>> _chunk<T>(List<T> items, int size) sync* {
    for (var i = 0; i < items.length; i += size) {
      yield items.sublist(i, i + size > items.length ? items.length : i + size);
    }
  }
}
