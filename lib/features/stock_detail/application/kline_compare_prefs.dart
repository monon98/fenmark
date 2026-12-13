import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/providers.dart';
import '../../market/data/market_index_prefs.dart';
import '../../settings/data/settings_store.dart';

/// 趋势图可选的对比基准（代码 → 名称），指数批量接口按日线拉取。
class KlineCompareBenchmark {
  const KlineCompareBenchmark(this.thscode, this.label);

  final String thscode;
  final String label;
}

/// 基准候选：覆盖常见宽基与成长指数。
const List<KlineCompareBenchmark> kCompareBenchmarkCatalog = [
  KlineCompareBenchmark('000300.SH', '沪深300'),
  KlineCompareBenchmark('000001.SH', '上证指数'),
  KlineCompareBenchmark('399001.SZ', '深证成指'),
  KlineCompareBenchmark('399006.SZ', '创业板指'),
  KlineCompareBenchmark('000688.SH', '科创50'),
  KlineCompareBenchmark('000905.SH', '中证500'),
  KlineCompareBenchmark('000852.SH', '中证1000'),
  KlineCompareBenchmark('000016.SH', '上证50'),
];

const List<String> _kDefaultBenchmarks = [
  '000300.SH',
  '000001.SH',
  '399001.SZ',
  '399006.SZ',
];

/// 趋势图基准选择（全局持久化在 `app_settings.kline_compare_benchmarks`）。
class KlineComparePrefs extends AsyncNotifier<List<String>> {
  static const _key = 'kline_compare_benchmarks';
  static const maxSelected = 4;

  SettingsStore get _store => SettingsStore(ref.read(appDatabaseProvider));

  /// 未手动选择时，默认跟市场首页展示的指数（取候选里有的、最多 [maxSelected] 个）。
  Future<List<String>> _defaultsFromMarketHome() async {
    try {
      final home = await ref.watch(marketIndexSelectionProvider.future);
      final known = {for (final item in kCompareBenchmarkCatalog) item.thscode};
      final picked = [
        for (final code in home)
          if (known.contains(code)) code,
      ].take(maxSelected).toList();
      if (picked.isNotEmpty) {
        return picked;
      }
    } on Object {
      // 数据库不可用（测试/首启）时退回固定默认。
    }
    return _kDefaultBenchmarks;
  }

  @override
  Future<List<String>> build() async {
    final defaults = await _defaultsFromMarketHome();
    final raw = await _store.readString(_key);
    if (raw == null || raw.isEmpty) {
      return defaults;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        return defaults;
      }
      final known = {for (final item in kCompareBenchmarkCatalog) item.thscode};
      final selected = [
        for (final value in decoded)
          if (value is String && known.contains(value)) value,
      ];
      return selected;
    } on FormatException {
      return defaults;
    }
  }

  /// 先写库再更新状态：失败时抛出，由调用方提示。
  Future<void> save(List<String> codes) async {
    final next = codes.take(maxSelected).toList();
    await _store.writeString(_key, jsonEncode(next));
    state = AsyncData(next);
  }
}

final klineComparePrefsProvider =
    AsyncNotifierProvider<KlineComparePrefs, List<String>>(
      KlineComparePrefs.new,
    );
