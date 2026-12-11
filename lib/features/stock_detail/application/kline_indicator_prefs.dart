import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../settings/data/settings_store.dart';

/// K 线指标参数：MA 周期（默认 5/10/20 三根，最多 4 根）与 MACD(12,26,9)。
///
/// 参数全局持久化在 `app_settings.kline_indicator_settings`（JSON），
/// 详情页与全屏页共用同一份，切换会话后仍生效。
class KlineIndicatorSettings {
  const KlineIndicatorSettings({
    this.maPeriods = const <int>[5, 10, 20],
    this.macdFast = 12,
    this.macdSlow = 26,
    this.macdSignal = 9,
  });

  static const KlineIndicatorSettings defaults = KlineIndicatorSettings();

  /// 升序、去重后的 MA 周期（最多 4 条，与图例颜色一一对应）。
  final List<int> maPeriods;
  final int macdFast;
  final int macdSlow;
  final int macdSignal;

  bool get isValid =>
      maPeriods.isNotEmpty == true &&
      maPeriods.length <= 4 &&
      maPeriods.every((p) => p > 1 && p <= 250) &&
      maPeriods.toSet().length == maPeriods.length &&
      macdFast >= 2 &&
      macdFast <= 100 &&
      macdSlow > macdFast &&
      macdSlow <= 200 &&
      macdSignal >= 1 &&
      macdSignal <= 100;

  KlineIndicatorSettings copyWith({
    List<int>? maPeriods,
    int? macdFast,
    int? macdSlow,
    int? macdSignal,
  }) => KlineIndicatorSettings(
    maPeriods: maPeriods ?? this.maPeriods,
    macdFast: macdFast ?? this.macdFast,
    macdSlow: macdSlow ?? this.macdSlow,
    macdSignal: macdSignal ?? this.macdSignal,
  );

  /// 规范化：MA 升序去重，最多少量条，保证图例颜色稳定。
  KlineIndicatorSettings normalized() {
    final periods = maPeriods.toSet().toList()..sort();
    return copyWith(maPeriods: periods);
  }

  String encode() => jsonEncode(<String, Object?>{
    'ma': maPeriods,
    'macd': <int>[macdFast, macdSlow, macdSignal],
  });

  static KlineIndicatorSettings decode(String? raw) {
    if (raw == null || raw.isEmpty) {
      return defaults;
    }
    try {
      final json = jsonDecode(raw);
      if (json is! Map<String, dynamic>) {
        return defaults;
      }
      final ma = (json['ma'] as List<dynamic>?)
          ?.whereType<num>()
          .map((value) => value.toInt())
          .toList();
      final macd = (json['macd'] as List<dynamic>?)
          ?.whereType<num>()
          .map((value) => value.toInt())
          .toList();
      if (ma == null || ma.isEmpty || macd == null || macd.length != 3) {
        return defaults;
      }
      final settings = KlineIndicatorSettings(
        maPeriods: ma,
        macdFast: macd[0],
        macdSlow: macd[1],
        macdSignal: macd[2],
      ).normalized();
      return settings.isValid ? settings : defaults;
    } on Object {
      return defaults;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is KlineIndicatorSettings &&
      other.maPeriods.length == maPeriods.length &&
      _sameList(other.maPeriods, maPeriods) &&
      other.macdFast == macdFast &&
      other.macdSlow == macdSlow &&
      other.macdSignal == macdSignal;

  @override
  int get hashCode =>
      Object.hash(Object.hashAll(maPeriods), macdFast, macdSlow, macdSignal);

  static bool _sameList(List<int> a, List<int> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) {
        return false;
      }
    }
    return true;
  }
}

/// 指标参数读取/保存；写库失败时回滚并抛出，由调用方提示。
class KlineIndicatorPrefs extends AsyncNotifier<KlineIndicatorSettings> {
  static const String key = 'kline_indicator_settings';

  @override
  Future<KlineIndicatorSettings> build() async {
    final store = SettingsStore(ref.watch(appDatabaseProvider));
    final stored = KlineIndicatorSettings.decode(
      await store.readString(KlineIndicatorPrefs.key),
    );
    // 旧版本默认四条均线（5/10/20/60），新默认三条：命中旧默认时自动收敛。
    final periods = stored.maPeriods;
    if (periods.length == 4 &&
        periods[0] == 5 &&
        periods[1] == 10 &&
        periods[2] == 20 &&
        periods[3] == 60) {
      return KlineIndicatorSettings.defaults;
    }
    return stored;
  }

  Future<void> save(KlineIndicatorSettings next) async {
    final normalized = next.normalized();
    if (!normalized.isValid) {
      throw ArgumentError('指标参数不合法');
    }
    final previous = state.valueOrNull ?? KlineIndicatorSettings.defaults;
    final store = SettingsStore(ref.read(appDatabaseProvider));
    state = AsyncData(normalized);
    try {
      await store.writeString(KlineIndicatorPrefs.key, normalized.encode());
    } on Object {
      state = AsyncData(previous);
      rethrow;
    }
  }
}

final klineIndicatorSettingsProvider =
    AsyncNotifierProvider<KlineIndicatorPrefs, KlineIndicatorSettings>(
      KlineIndicatorPrefs.new,
    );
