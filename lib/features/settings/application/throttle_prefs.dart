import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../data/settings_store.dart';

/// 「网络节流」开关（`app_settings.throttle_mode`，默认关闭）。
///
/// 开启后只影响**可延迟的展示类流量**：资讯/自选列表封面与配图不自动下载
/// （点按该图才加载），Web 文章页需手动确认后才发起加载。
/// 行情、K 线等核心数据不受影响。
class ThrottleModeController extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    final store = SettingsStore(ref.watch(appDatabaseProvider));
    return store.readBool(SettingsStore.throttleModeKey);
  }

  Future<void> setEnabled(bool value) async {
    final store = SettingsStore(ref.read(appDatabaseProvider));
    state = AsyncData(value);
    try {
      await store.writeBool(SettingsStore.throttleModeKey, value);
    } on Object {
      state = AsyncData(!value);
      rethrow;
    }
  }
}

final throttleModeProvider =
    AsyncNotifierProvider<ThrottleModeController, bool>(
      ThrottleModeController.new,
    );

/// 给非 Widget 代码用的便捷读取（Widget 内仍建议 watch 以自动重建）。
bool throttleModeOf(WidgetRef ref) =>
    ref.watch(throttleModeProvider).valueOrNull ?? false;
