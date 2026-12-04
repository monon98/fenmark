// 探针 CLI：对真实服务端逐个调用，判断「服务端现在还能不能拿到数据」。
//
// 用法：
//   HITHINK_API_KEY=xxx dart run tool/push_probe.dart           # 跑全部
//   HITHINK_API_KEY=xxx dart run tool/push_probe.dart news_hot_list fund_holdings
//   HITHINK_API_KEY=xxx dart run tool/push_probe.dart --json     # 输出 JSON 报告
//
// 全部通过退出码 0，否则 1（可挂进定时任务/CI）。

import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:fin_pulse/core/config/app_config.dart';
import 'package:fin_pulse/core/push/probe_runner.dart';
import 'package:fin_pulse/core/push/probe_targets.dart';

/// 每个探针的请求路径。
String _pathOf(ProbeTarget target) {
  switch (target.id) {
    case 'quote_snapshot':
      return '/api/a-share/prices/snapshot';
    case 'index_snapshot':
      return '/api/a-share-index/prices/snapshot';
    case 'kline_daily':
      return '/api/a-share/prices/historical';
    case 'valuations':
      return '/api/a-share/valuations/snapshot';
    case 'financials':
      return '/api/a-share/financials/indicators';
    case 'index_constituents':
      return '/api/a-share-index/constituents/ths-stock-list';
    case 'fund_profile':
      return '/api/fund/profile/detail';
    case 'fund_holdings':
      return '/api/fund/portfolio/holdings';
    case 'fund_snapshot':
      return '/api/fund/market/snapshot';
    case 'news_hot_list':
      return '/api/news/topic/hot-list';
    case 'news_flash':
      return '/api/news/flash/list';
    case 'news_stock_timeline':
      return '/api/news/stock/timeline-list';
    case 'ticker_search':
      return '/api/meta/tickers/search';
    default:
      throw ArgumentError('未知探针：${target.id}');
  }
}

Future<ProbeFetch> _fetch(ProbeTarget target, Dio dio, String apiKey) async {
  final response = await dio.get<Object?>(
    '${AppConfig.apiBaseUrl}${_pathOf(target)}',
    queryParameters: target.sample,
    options: Options(
      headers: {AppConfig.apiKeyHeader: apiKey},
      validateStatus: (_) => true,
      responseType: ResponseType.plain,
    ),
  );
  final raw = response.data;
  Map<String, dynamic>? payload;
  if (raw is Map<String, dynamic>) {
    payload = raw;
  } else if (raw is String) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) payload = decoded;
    } on FormatException {
      // 非 JSON（例如 Tomcat 的 400 HTML），保留给 HTTP 状态判断。
    }
  }
  final status = response.statusCode;
  final failed = status == null || status >= 400;
  return ProbeFetch(
    payload: payload,
    statusCode: status,
    error: failed ? 'HTTP $status' : null,
  );
}

Future<void> main(List<String> args) async {
  final jsonOutput = args.contains('--json');
  final ids = args.where((arg) => !arg.startsWith('-')).toList();
  final targets = ids.isEmpty
      ? kProbeTargets
      : kProbeTargets.where((target) => ids.contains(target.id)).toList();
  if (targets.isEmpty) {
    stderr.writeln('没有匹配的探针：$ids');
    exit(2);
  }

  final apiKey =
      Platform.environment['HITHINK_API_KEY'] ??
      Platform.environment['HITHINK_TOKEN'];
  if (apiKey == null || apiKey.trim().isEmpty) {
    stderr.writeln('缺少 HITHINK_API_KEY 环境变量');
    exit(2);
  }

  final dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      sendTimeout: const Duration(seconds: 10),
    ),
  );
  final report = await runProbes(
    targets,
    (target) => _fetch(target, dio, apiKey.trim()),
  );

  if (jsonOutput) {
    stdout.writeln(const JsonEncoder.withIndent('  ').convert(report.toJson()));
  } else {
    stdout.write(report.toMarkdown());
  }
  exit(probeExitCode(report));
}
