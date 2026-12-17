import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/providers.dart';
import '../../../l10n/l10n.dart';
import '../../market/data/market_index_prefs.dart';
import '../../settings/data/settings_store.dart';

/// 趋势图可选的对比基准（代码 → 名称），指数批量接口按日线拉取。
class KlineCompareBenchmark {
  const KlineCompareBenchmark(this.thscode);

  final String thscode;

  /// 展示名按当前语言取，不缓存。
  String get label => switch (thscode) {
    '000300.SH' => L10n.current.stockBenchmarkCsi300,
    '000001.SH' => L10n.current.stockBenchmarkSseComposite,
    '399001.SZ' => L10n.current.stockBenchmarkSzseComponent,
    '399006.SZ' => L10n.current.stockBenchmarkChiNext,
    '000688.SH' => L10n.current.stockBenchmarkStar50,
    '000905.SH' => L10n.current.stockBenchmarkCsi500,
    '000852.SH' => L10n.current.stockBenchmarkCsi1000,
    '000016.SH' => L10n.current.stockBenchmarkSse50,
    _ => thscode,
  };
}

/// 基准候选：覆盖常见宽基与成长指数。
const List<KlineCompareBenchmark> kCompareBenchmarkCatalog = [
  KlineCompareBenchmark('000300.SH'),
  KlineCompareBenchmark('000001.SH'),
  KlineCompareBenchmark('399001.SZ'),
  KlineCompareBenchmark('399006.SZ'),
  KlineCompareBenchmark('000688.SH'),
  KlineCompareBenchmark('000905.SH'),
  KlineCompareBenchmark('000852.SH'),
  KlineCompareBenchmark('000016.SH'),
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
