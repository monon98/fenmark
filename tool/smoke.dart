// 无 UI 冒烟校验：在「不能派生 flutter test 子进程」的环境里，
// 直接跑 `dart tool/smoke.dart` 验证模型解析与格式化（纯 Dart，无 dart:ui）。
//
// 覆盖：Quote / Kline / Instrument / Valuation 的容错解析 + Fmt 输出。
// 需要 flutter_test 的场景请用 `flutter test`（见 docs/testing-plan.md）。
import 'dart:convert';
import 'dart:io';

import 'package:fin_pulse/core/models/instrument.dart';
import 'package:fin_pulse/core/models/kline.dart';
import 'package:fin_pulse/core/models/quote.dart';
import 'package:fin_pulse/core/models/valuation.dart';
import 'package:fin_pulse/core/utils/formatters.dart';

int _passed = 0;
final List<String> _failures = <String>[];

void _check(bool condition, String message) {
  if (condition) {
    _passed++;
  } else {
    _failures.add(message);
  }
}

/// 夹具优先取 `tool/fixtures/api`（工具专用），其次回退到测试夹具。
Map<String, dynamic> _load(String name) {
  final toolFile = File('tool/fixtures/api/$name');
  final file = toolFile.existsSync()
      ? toolFile
      : File('test/fixtures/api/$name');
  return jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
}

void main() {
  // 1. 行情快照
  final snapshot = _load('snapshot_ok.json');
  final data = snapshot['data'] as Map<String, dynamic>;
  final readyAt = data['timestamp'] as int?;
  // 客户端行为一致：条目缺 timestamp 时回退到信封级时间戳。
  final items = (data['item'] as List<dynamic>)
      .cast<Map<String, dynamic>>()
      .map((json) {
        final quote = Quote.fromJson(json);
        return quote.copyWith(timestamp: quote.timestamp ?? readyAt);
      })
      .toList();
  _check(items.length == 2, '快照应有 2 条，实际 ${items.length}');
  _check(items.first.thscode == '600519.SH', '快照首条代码');
  _check(items.first.lastPrice == 1688.88, '快照首条收盘价');
  _check(items.first.isUp, '快照首条应判定为上涨');
  _check(items[1].isDown, '快照第二条应判定为下跌');
  _check(
    items.first.asOf == DateTime.fromMillisecondsSinceEpoch(1784736000000),
    '快照时间戳换算',
  );

  // 2. 日 K
  final history = _load('history_ok.json');
  final bars =
      ((history['data'] as Map<String, dynamic>)['item'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map(Kline.fromJson)
          .toList();
  _check(bars.isNotEmpty, '日K 不应为空');
  _check(bars.first.interval == KlineInterval.day, '日K 周期默认 1d');
  _check(bars.first.closePrice != null, '日K 收盘价可解析');

  // 3. 标的检索（服务端 asset_type 短横线写法）
  final tickers = _load('tickers_search.json');
  final instruments =
      ((tickers['data'] as Map<String, dynamic>)['item'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map(Instrument.fromJson)
          .toList();
  _check(instruments.isNotEmpty, '检索结果不应为空');
  _check(
    instruments.any((e) => e.assetType != AssetType.unknown),
    'asset_type 应至少有一条被正确映射',
  );
  _check(instruments.first.name.isNotEmpty, '检索结果应有中文名');

  // 4. 估值
  final valuations = _load('valuations_ok.json');
  final values =
      ((valuations['data'] as Map<String, dynamic>)['item'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map(Valuation.fromJson)
          .toList();
  _check(values.length == 1, '估值快照应有 1 条');
  _check(values.first.peTtm != null, 'PE(TTM) 可解析');
  _check(values.first.hasAnyMetric, '估值应有有效指标');

  // 5. 容错：字符串数字 / 缺字段
  final tolerant = Quote.fromJson(const <String, dynamic>{
    'thscode': '000001.SZ',
    'last_price': '11.5',
    'price_change': '-0.2',
  });
  _check(tolerant.lastPrice == 11.5, '字符串数字应可解析');
  _check(tolerant.isDown, '字符串负数应判定为下跌');
  _check(
    Quote.fromJson(const <String, dynamic>{'thscode': 'X'}).lastPrice == null,
    '缺失字段应为 null',
  );

  // 6. 错误信封（仅验证结构字段可读，业务错误映射在 flutter test 内覆盖）
  final error = _load('error_rate_limit.json');
  _check(error['code'] == 429, '限流 fixture 的 code 应为 429');

  // 7. 格式化
  _check(Fmt.price(1234.5) == '1,234.50', 'Fmt.price 千分位');
  _check(Fmt.price(null) == '--', 'Fmt.price 空值');
  _check(Fmt.change(-1.2) == '-1.20', 'Fmt.change 负号');
  _check(Fmt.percent(1.74) == '+1.74%', 'Fmt.percent 正号');
  _check(Fmt.percent(null) == '--', 'Fmt.percent 空值');
  _check(Fmt.compact(15000) == '1.50万', 'Fmt.compact 万');
  _check(Fmt.compact(250000000) == '2.50亿', 'Fmt.compact 亿');

  if (_failures.isEmpty) {
    stdout.writeln('SMOKE PASS: $_passed checks');
    return;
  }
  stderr.writeln(
    'SMOKE FAIL: ${_failures.length} of ${_passed + _failures.length}',
  );
  for (final failure in _failures) {
    stderr.writeln('  - $failure');
  }
  exitCode = 1;
}
