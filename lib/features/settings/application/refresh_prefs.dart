import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../data/settings_store.dart';

/// 「仅 Wi-Fi 刷新」开关（`app_settings.wifi_only_refresh`）。
///
/// 语义：打开后，市场页的**自动刷新**与下拉刷新都会先探测网络类型；
/// 走移动数据时跳过并提示。手动改回真实请求永远是用户显式关闭开关的结果，
/// 所以这里不做「静默降级」，避免用户以为刷新成功。
class WifiOnlyRefreshController extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    final store = SettingsStore(ref.watch(appDatabaseProvider));
    return store.readBool(SettingsStore.wifiOnlyRefreshKey);
  }

  /// 切换开关：先更新 UI，写库失败时回滚并抛出，由调用方提示。
  Future<void> setEnabled(bool value) async {
    final store = SettingsStore(ref.read(appDatabaseProvider));
    state = AsyncData(value);
    try {
      await store.writeBool(SettingsStore.wifiOnlyRefreshKey, value);
    } on Object {
      state = AsyncData(!value);
      rethrow;
    }
  }
}

final wifiOnlyRefreshProvider =
    AsyncNotifierProvider<WifiOnlyRefreshController, bool>(
      WifiOnlyRefreshController.new,
    );
