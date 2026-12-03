import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../data/settings_store.dart';

/// 涨跌配色（`app_settings.rise_fall_inverted`）。
///
/// `false`（默认）= A 股惯例「红涨绿跌」；`true` = 国际惯例「绿涨红跌」。
/// 只交换上涨/下跌语义色，平盘色与品牌色不变，因此不影响 WCAG 对比度。
class RiseFallInvertedController extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    final store = SettingsStore(ref.watch(appDatabaseProvider));
    return store.readBool(SettingsStore.riseFallInvertedKey);
  }

  /// 切换配色：先更新 UI，写库失败时回滚并抛出，由调用方提示。
  Future<void> setInverted(bool value) async {
    final store = SettingsStore(ref.read(appDatabaseProvider));
    state = AsyncData(value);
    try {
      await store.writeBool(SettingsStore.riseFallInvertedKey, value);
    } on Object {
      state = AsyncData(!value);
      rethrow;
    }
  }
}

final riseFallInvertedProvider =
    AsyncNotifierProvider<RiseFallInvertedController, bool>(
      RiseFallInvertedController.new,
    );
