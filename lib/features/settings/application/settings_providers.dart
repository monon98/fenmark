import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../data/export_saver.dart';
import '../data/settings_store.dart';

/// `app_settings` 读写单例（各设置项共享同一连接）。
final settingsStoreProvider = Provider<SettingsStore>(
  (ref) => SettingsStore(ref.watch(appDatabaseProvider)),
);

/// 导出时使用的系统保存框；测试可覆盖为内存实现。
final exportSaveDialogProvider = Provider<ExportSaveDialog>(
  (ref) => systemExportSaveDialog,
);
