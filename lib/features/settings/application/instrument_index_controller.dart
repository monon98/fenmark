import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/models/instrument.dart';
import '../../../l10n/l10n.dart';
import 'settings_providers.dart';

/// 本地全量标的索引的当前状态。
class InstrumentIndexState {
  const InstrumentIndexState({
    this.enabled = false,
    this.builtAtMs,
    this.count = 0,
    this.building = false,
    this.progress = 0,
    this.error,
  });

  /// 设置里是否开启「闲时自动构建」。
  final bool enabled;

  /// 最近一次构建完成时间（毫秒），null 表示从未建好。
  final int? builtAtMs;

  /// 本地标的表行数。
  final int count;

  /// 是否正在构建（构建期间搜索走接口）。
  final bool building;

  /// 构建进度 0..1。
  final double progress;

  /// 最近一次失败原因（展示用）。
  final String? error;

  bool get ready => !building && builtAtMs != null && count > 0;

  InstrumentIndexState copyWith({
    bool? enabled,
    int? builtAtMs,
    int? count,
    bool? building,
    double? progress,
    String? error,
    bool clearError = false,
  }) => InstrumentIndexState(
    enabled: enabled ?? this.enabled,
    builtAtMs: builtAtMs ?? this.builtAtMs,
    count: count ?? this.count,
    building: building ?? this.building,
    progress: progress ?? this.progress,
    error: clearError ? null : (error ?? this.error),
  );
}

/// 本地全量标的索引：设置开关 + 闲时后台构建。
///
/// 一次全量约 8 页（10000/页），构建完成前搜索继续走接口；完成后搜索优先
/// 走本地模糊匹配，做到离线、按类型过滤且不受限流影响。
class InstrumentIndexController extends AsyncNotifier<InstrumentIndexState> {
  static const String enabledKey = 'instrument_index_enabled';
  static const String builtAtKey = 'instrument_index_built_at';
  static const int pageSize = 10000;

  /// 服务端当前总量（估算进度用；接口不返回 total）。
  static const int expectedTotal = 79072;

  @override
  Future<InstrumentIndexState> build() async {
    final settings = ref.read(settingsStoreProvider);
    final count = await ref.watch(instrumentRepositoryProvider).countLocal();
    return InstrumentIndexState(
      enabled: await settings.readBool(enabledKey),
      builtAtMs: await settings.readInt(builtAtKey),
      count: count,
    );
  }

  Future<void> setEnabled(bool value) async {
    final settings = ref.read(settingsStoreProvider);
    await settings.writeBool(enabledKey, value);
    final current = state.valueOrNull ?? const InstrumentIndexState();
    state = AsyncData(current.copyWith(enabled: value));
    if (value) {
      await maybeAutoBuild();
    }
  }

  /// 闲时调用：开启且从未构建（或超过 7 天）时自动构建。
  Future<void> maybeAutoBuild() async {
    final current = state.valueOrNull;
    if (current == null || current.building || !current.enabled) {
      return;
    }
    final built = current.builtAtMs;
    final stale =
        built == null ||
        DateTime.now().millisecondsSinceEpoch - built >
            const Duration(days: 7).inMilliseconds;
    if (!stale) {
      return;
    }
    await buildIndex();
  }

  /// 构建/重建本地全量索引（构建中重复调用直接返回）。
  Future<void> buildIndex() async {
    final current = state.valueOrNull ?? const InstrumentIndexState();
    if (current.building) {
      return;
    }
    state = AsyncData(
      current.copyWith(building: true, progress: 0, clearError: true),
    );

    final client = ref.read(hithinkClientProvider);
    final repository = ref.read(instrumentRepositoryProvider);
    var offset = 0;
    var fetched = 0;
    final seen = <String>{};

    try {
      while (true) {
        final page = await client.fetchTickerCatalogPage(
          limit: pageSize,
          offset: offset,
        );
        if (page.isEmpty) {
          break;
        }
        // 翻页期间新基金/退市会轻微挪位，按 thscode 去重避免重复写入。
        final fresh = <Instrument>[
          for (final item in page)
            if (seen.add(item.thscode)) item,
        ];
        await repository.upsertAll(fresh);
        fetched += page.length;
        offset += page.length;
        final live = state.valueOrNull;
        if (live == null || !live.building) {
          return; // 被取消
        }
        state = AsyncData(
          live.copyWith(
            progress: (fetched / expectedTotal).clamp(0, 0.99),
            count: fetched,
          ),
        );
        if (page.length < pageSize) {
          break;
        }
      }

      final now = DateTime.now().millisecondsSinceEpoch;
      await ref.read(settingsStoreProvider).writeInt(builtAtKey, now);
      final count = await repository.countLocal();
      state = AsyncData(
        InstrumentIndexState(
          enabled: state.valueOrNull?.enabled ?? true,
          builtAtMs: now,
          count: count,
          progress: 1,
        ),
      );
    } catch (error) {
      final live = state.valueOrNull ?? const InstrumentIndexState();
      state = AsyncData(
        live.copyWith(
          building: false,
          error: L10n.current.settingsIndexBuildFailed('$error'),
        ),
      );
    }
  }
}

/// 本地全量标的索引状态。
final instrumentIndexProvider =
    AsyncNotifierProvider<InstrumentIndexController, InstrumentIndexState>(
      InstrumentIndexController.new,
    );

/// 搜索是否应优先走本地全量索引。
final instrumentIndexReadyProvider = Provider<bool>((ref) {
  final value = ref.watch(instrumentIndexProvider).valueOrNull;
  return value?.ready ?? false;
});
