import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../settings/data/settings_store.dart';
import 'kline_indicators/models.dart';
import 'kline_indicators/registry.dart';

/// K 线指标设置 v2：所有指标参数（即使未启用也保留）+ 主图单选 + 有序副图。
///
/// 持久化在 `app_settings.kline_indicator_settings_v2`；旧 v1 key 保留只读迁移。
class KlineIndicatorSettings {
  KlineIndicatorSettings({
    Map<IndicatorId, IndicatorParams>? params,
    this.selectedOverlay = IndicatorId.ma,
    List<int>? visibleMaPeriods,
    List<IndicatorId>? panes,
  }) : params = Map<IndicatorId, IndicatorParams>.unmodifiable({
         for (final id in IndicatorId.values)
           id: params?[id] ?? defaultIndicatorParams(id),
       }),
       visibleMaPeriods = List<int>.unmodifiable(
         visibleMaPeriods ??
             (params?[IndicatorId.ma]?.intsOf('periods') ??
                 const <int>[5, 10, 20]),
       ),
       panes = List<IndicatorId>.unmodifiable(panes ?? const [IndicatorId.vol]);

  static final KlineIndicatorSettings defaults = KlineIndicatorSettings();

  /// 所有已知指标的参数（未启用也不丢）。
  final Map<IndicatorId, IndicatorParams> params;

  /// 主图叠加单选；null 表示不叠加。
  final IndicatorId? selectedOverlay;

  /// MA 逐线显示集合（`params[ma].periods` 的子集，可为空）。
  final List<int> visibleMaPeriods;

  /// 有序副图，最多 2 个。
  final List<IndicatorId> panes;

  IndicatorParams paramsOf(IndicatorId id) =>
      params[id] ?? defaultIndicatorParams(id);

  // 兼容旧调用面：只读当前参数。
  List<int> get maPeriods => paramsOf(IndicatorId.ma).intsOf('periods');
  int get macdFast => paramsOf(IndicatorId.macd).intOf('fast');
  int get macdSlow => paramsOf(IndicatorId.macd).intOf('slow');
  int get macdSignal => paramsOf(IndicatorId.macd).intOf('signal');

  KlineIndicatorSettings copyWith({
    Map<IndicatorId, IndicatorParams>? params,
    IndicatorId? selectedOverlay,
    bool clearOverlay = false,
    List<int>? visibleMaPeriods,
    List<IndicatorId>? panes,
  }) => KlineIndicatorSettings(
    params: params ?? this.params,
    selectedOverlay: clearOverlay
        ? null
        : (selectedOverlay ?? this.selectedOverlay),
    visibleMaPeriods: visibleMaPeriods ?? this.visibleMaPeriods,
    panes: panes ?? this.panes,
  );

  /// 规范化：排序去重列表、截断副图、过滤非法叠加/副图 id、同步 visible 子集。
  KlineIndicatorSettings normalized() {
    final normalizedParams = <IndicatorId, IndicatorParams>{
      for (final id in IndicatorId.values)
        id: normalizeIndicatorParams(id, paramsOf(id)),
    };
    final ma = normalizedParams[IndicatorId.ma]!.intsOf('periods');
    final visible = <int>{
      for (final p in visibleMaPeriods)
        if (ma.contains(p)) p,
    }.toList()..sort();
    final seenPanes = <IndicatorId>{};
    final cleanPanes = <IndicatorId>[];
    for (final id in panes) {
      if (!id.isPane || !seenPanes.add(id)) continue;
      cleanPanes.add(id);
      if (cleanPanes.length == 2) break;
    }
    return KlineIndicatorSettings(
      params: normalizedParams,
      selectedOverlay: selectedOverlay != null && selectedOverlay!.isOverlay
          ? selectedOverlay
          : null,
      visibleMaPeriods: visible,
      panes: cleanPanes,
    );
  }

  List<IndicatorParamIssue> validate() => [
    for (final id in IndicatorId.values)
      ...validateIndicatorParams(id, paramsOf(id)),
  ];

  bool get isValid => validate().isEmpty;

  String encode() => jsonEncode(<String, Object?>{
    'v': 2,
    'params': <String, Object?>{
      for (final id in IndicatorId.values)
        id.name: <String, Object?>{
          for (final entry in paramsOf(id).values.entries)
            entry.key: entry.value is List<int>
                ? List<int>.of(entry.value as List<int>)
                : entry.value,
        },
    },
    'selectedOverlay': selectedOverlay?.name,
    'visibleMaPeriods': List<int>.of(visibleMaPeriods),
    'panes': [for (final id in panes) id.name],
  });

  /// 宽容解码：识别 v2 与旧 v1；null/损坏返回默认值，绝不抛异常。
  static KlineIndicatorSettings decode(String? raw) {
    if (raw == null || raw.isEmpty) return defaults;
    try {
      final json = jsonDecode(raw);
      if (json is! Map) return defaults;
      return _decodeMap(json);
    } on Object {
      return defaults;
    }
  }

  static KlineIndicatorSettings _decodeMap(Map<dynamic, dynamic> json) {
    final isV2 =
        json['v'] == 2 ||
        json.containsKey('params') ||
        json.containsKey('selectedOverlay') ||
        json.containsKey('panes') ||
        json.containsKey('visibleMaPeriods');
    return isV2 ? _decodeV2(json) : _decodeV1(json);
  }

  static KlineIndicatorSettings _decodeV2(Map<dynamic, dynamic> json) {
    final rawParams = json['params'];
    final params = <IndicatorId, IndicatorParams>{};
    for (final id in IndicatorId.values) {
      final raw = rawParams is Map ? rawParams[id.name] : null;
      params[id] = raw == null
          ? defaultIndicatorParams(id)
          : decodeIndicatorParams(id, raw);
    }
    IndicatorId? overlay = IndicatorId.ma;
    if (json.containsKey('selectedOverlay')) {
      final raw = json['selectedOverlay'];
      overlay = raw is String
          ? IndicatorId.values
                .where((id) => id.name == raw && id.isOverlay)
                .firstOrNull
          : null;
    }
    final ma = params[IndicatorId.ma]!.intsOf('periods');
    var visible = List<int>.of(ma);
    final rawVisible = json['visibleMaPeriods'];
    if (rawVisible is List) {
      visible = <int>{
        for (final item in rawVisible)
          if (item is int && ma.contains(item)) item,
      }.toList()..sort();
    }
    var panes = <IndicatorId>[IndicatorId.vol];
    if (json.containsKey('panes')) {
      final rawPanes = json['panes'];
      if (rawPanes is List) {
        final seen = <IndicatorId>{};
        panes = <IndicatorId>[];
        for (final item in rawPanes) {
          if (item is! String) continue;
          final id = IndicatorId.values
              .where((value) => value.name == item && value.isPane)
              .firstOrNull;
          if (id == null || !seen.add(id)) continue;
          panes.add(id);
          if (panes.length == 2) break;
        }
      }
    }
    return KlineIndicatorSettings(
      params: params,
      selectedOverlay: overlay,
      visibleMaPeriods: visible,
      panes: panes,
    );
  }

  /// v1：`{ma:[...], macd:[fast,slow,signal]}`。
  static KlineIndicatorSettings _decodeV1(Map<dynamic, dynamic> json) {
    final maRaw = json['ma'];
    final macdRaw = json['macd'];
    if (maRaw is! List || macdRaw is! List || macdRaw.length != 3) {
      return defaults;
    }
    var maPeriods = <int>[];
    for (final item in maRaw) {
      if (item is! num || !item.isFinite || item != item.roundToDouble()) {
        maPeriods = <int>[];
        break;
      }
      maPeriods.add(item.toInt());
    }
    maPeriods = maPeriods.toSet().toList()..sort();
    // 旧版本默认四条均线（5/10/20/60）收敛为新默认三条。
    if (maPeriods.length == 4 &&
        maPeriods[0] == 5 &&
        maPeriods[1] == 10 &&
        maPeriods[2] == 20 &&
        maPeriods[3] == 60) {
      maPeriods = const [5, 10, 20];
    } else if (maPeriods.length > 4) {
      maPeriods = maPeriods.sublist(0, 4);
    }
    final maParams = normalizeIndicatorParams(
      IndicatorId.ma,
      IndicatorParams({'periods': maPeriods}),
    );
    final validMa = isValidIndicatorParams(IndicatorId.ma, maParams)
        ? maParams
        : defaultIndicatorParams(IndicatorId.ma);
    final macd = <int>[];
    var macdOk = true;
    for (final item in macdRaw) {
      if (item is! num || !item.isFinite || item != item.roundToDouble()) {
        macdOk = false;
        break;
      }
      macd.add(item.toInt());
    }
    var macdParams = defaultIndicatorParams(IndicatorId.macd);
    if (macdOk) {
      final candidate = IndicatorParams({
        'fast': macd[0],
        'slow': macd[1],
        'signal': macd[2],
      });
      if (isValidIndicatorParams(IndicatorId.macd, candidate)) {
        macdParams = candidate;
      }
    }
    final periods = validMa.intsOf('periods');
    return KlineIndicatorSettings(
      params: {IndicatorId.ma: validMa, IndicatorId.macd: macdParams},
      selectedOverlay: IndicatorId.ma,
      visibleMaPeriods: periods,
      panes: const [IndicatorId.vol],
    );
  }

  @override
  bool operator ==(Object other) {
    if (other is! KlineIndicatorSettings ||
        other.selectedOverlay != selectedOverlay ||
        other.panes.length != panes.length ||
        other.visibleMaPeriods.length != visibleMaPeriods.length) {
      return false;
    }
    for (var i = 0; i < panes.length; i++) {
      if (panes[i] != other.panes[i]) return false;
    }
    for (var i = 0; i < visibleMaPeriods.length; i++) {
      if (visibleMaPeriods[i] != other.visibleMaPeriods[i]) return false;
    }
    for (final id in IndicatorId.values) {
      if (paramsOf(id) != other.paramsOf(id)) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    selectedOverlay,
    Object.hashAll(panes),
    Object.hashAll(visibleMaPeriods),
    Object.hashAll([for (final id in IndicatorId.values) paramsOf(id)]),
  );
}

/// 指标参数读取/保存；写库失败时回滚并抛出，由调用方提示。
class KlineIndicatorPrefs extends AsyncNotifier<KlineIndicatorSettings> {
  static const String key = 'kline_indicator_settings';
  static const String keyV2 = 'kline_indicator_settings_v2';

  @override
  Future<KlineIndicatorSettings> build() async {
    final store = SettingsStore(ref.watch(appDatabaseProvider));
    final v2 = await store.readString(keyV2);
    if (v2 != null && v2.isNotEmpty) {
      return KlineIndicatorSettings.decode(v2).normalized();
    }
    final v1 = await store.readString(key);
    return KlineIndicatorSettings.decode(v1).normalized();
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
      await store.writeString(keyV2, normalized.encode());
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
