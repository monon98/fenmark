import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../app/app_shell.dart';
import '../../../core/config/app_config.dart';
import '../../../core/di/providers.dart';
import '../../../core/error/app_error.dart';
import '../../../core/security/redact.dart';
import '../../../core/storage/app_database.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/option_sheet.dart';
import '../../../shared/widgets/quote_widgets.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/state_views.dart';
import '../../watchlist/application/watchlist_providers.dart';
import '../../news/application/news_providers.dart';
import '../../stock_detail/application/kline_compare_prefs.dart';
import '../../stock_detail/application/kline_indicator_prefs.dart';
import '../application/cache_stats_provider.dart';
import '../application/app_language_controller.dart';
import '../application/color_prefs.dart';
import '../application/refresh_prefs.dart';
import '../application/settings_providers.dart';
import '../application/throttle_prefs.dart';
import '../application/theme_accent_controller.dart';
import '../application/theme_mode_controller.dart';
import 'app_update_panel.dart';
import '../application/instrument_index_controller.dart';
import '../data/settings_store.dart';
import '../data/export_saver.dart';
import '../data/import_picker.dart';
import '../data/watchlist_csv.dart';
import '../../../shared/widgets/top_toast.dart';
import '../../../shared/widgets/app_dialog.dart';
import '../../../shared/widgets/max_content_width.dart';
import '../../../l10n/app_language.dart';
import '../../../l10n/l10n.dart';

/// 设置页：API Key、连接状态、数据管理、数据源、缓存、关于
/// （`docs/settings-page-api-token.md`）。
///
/// 「最后校验时间」持久化在 SQLite `app_settings` 表（key =
/// `last_token_check_at`）：跨启动仍有意义，且不进 secure storage
/// （Key 本身绝不落库）。
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  /// 连接测试进行中：按钮置灰 + 行内 loading，不遮全屏。
  bool _testing = false;

  /// 数据管理操作进行中（导出/导入都是 IO，期间禁止重复点击）。
  bool _exportingDb = false;
  bool _exporting = false;
  bool _importingCsv = false;
  bool _importingDb = false;

  /// 上一次测试结果；失败时保留，便于对照重试。
  _ProbeResult? _probe;

  bool _lastCheckLoaded = false;
  DateTime? _lastCheckAt;
  bool _aboutExpanded = false;

  @override
  void initState() {
    super.initState();
    _loadLastCheckAt();
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final l10n = L10n.current;
    final tokenAsync = ref.watch(apiTokenControllerProvider);
    ref.listen<AsyncValue<String?>>(apiTokenControllerProvider, (
      previous,
      next,
    ) {
      // 连接测试结果只对当时的 Key 有效；换 Key 后清掉旧 Key 的 429 等旧结果。
      final nextToken = next.valueOrNull;
      if (next.hasValue && nextToken != previous?.valueOrNull) {
        setState(() => _probe = null);
      }
    });
    final token = tokenAsync.valueOrNull;
    final tokenLoading = tokenAsync.isLoading && !tokenAsync.hasValue;
    final masked = tokenLoading
        ? l10n.settingsReading
        : token == null
        ? l10n.settingsNotConfigured
        : Redact.apiKey(token);

    return Scaffold(
      appBar: TabAppBar(title: L10n.current.settingsTitle, showSearch: false),
      body: MaxContentWidth(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.sm,
            AppSpacing.page,
            AppSpacing.xxl,
          ),
          children: [
            _sectionHeader(
              l10n.settingsAccountSection,
              trailing: AppButton(
                token == null ? l10n.settingsGoConfigure : l10n.settingsReplace,
                variant: AppButtonVariant.text,
                onPressed: tokenLoading
                    ? null
                    : () => context.push('/settings/token'),
              ),
            ),
            _buildAccountCard(context, palette, token, masked, tokenLoading),
            const SizedBox(height: AppSpacing.lg),
            _sectionHeader(l10n.settingsAppearanceSection),
            _buildAppearanceCard(palette),
            const SizedBox(height: AppSpacing.lg),
            _sectionHeader(l10n.settingsNetworkSection),
            _buildNetworkCard(palette),
            const SizedBox(height: AppSpacing.lg),
            _sectionHeader(l10n.settingsCacheSection),
            SectionCard(child: _buildCacheBody(context, ref, palette)),
            const SizedBox(height: AppSpacing.md),
            _sectionHeader(l10n.settingsIndexSection),
            _buildLocalIndexCard(palette),
            const SizedBox(height: AppSpacing.lg),
            _sectionHeader(l10n.settingsDataSection),
            _buildDataManagementCard(palette),
            const SizedBox(height: AppSpacing.lg),
            _sectionHeader(l10n.settingsUpdateSection),
            const AppUpdateSection(),
            const SizedBox(height: AppSpacing.lg),
            _sectionHeader(l10n.settingsResetSection),
            _buildResetCard(palette),
            const SizedBox(height: AppSpacing.lg),
            _sectionHeader(l10n.settingsAboutSection),
            _buildAboutCard(palette),
          ],
        ),
      ),
    );
  }

  /// 统一区块头：18 号标题（与市场页一致），可选右侧操作。
  Widget _sectionHeader(String title, {Widget? trailing}) {
    final palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs, bottom: AppSpacing.sm),
      child: AppTitleRow(
        title: Text(
          title,
          style: AppTextStyles.sheetTitle.copyWith(color: palette.text),
        ),
        trailing: trailing,
      ),
    );
  }

  /// 账户与连接：API Key + 最后校验 + 行内「测试连接」，不再单独占卡。
  Widget _buildAccountCard(
    BuildContext context,
    AppPalette palette,
    String? token,
    String masked,
    bool tokenLoading,
  ) {
    final l10n = L10n.current;
    final probe = _probe;
    final resultColor = probe == null
        ? palette.muted
        : probe.ok
        ? palette.downText
        : palette.dangerText;
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InfoRow(label: 'API Key', value: masked),
          InfoRow(
            label: l10n.settingsLastTested,
            value: !_lastCheckLoaded
                ? l10n.settingsReading
                : _lastCheckAt == null
                ? l10n.settingsNoRecord
                : Fmt.fullDateTime(_lastCheckAt),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AppButton(
                _testing ? l10n.settingsTesting : l10n.settingsTestConnection,
                variant: AppButtonVariant.secondary,
                icon: Icons.network_check_rounded,
                loading: _testing,
                onPressed: tokenLoading ? null : _testConnection,
              ),
              if (probe != null)
                Text(
                  probe.ok
                      ? l10n.settingsProbeOk(probe.elapsedMs!)
                      : probe.message,
                  style: TextStyle(color: resultColor, fontSize: 12),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.settingsKeyStorageHint,
            style: TextStyle(color: palette.muted, fontSize: 12, height: 1.6),
          ),
        ],
      ),
    );
  }

  /// 关于：首屏保留数据源、版本与免责；开发者信息与缓存口径折叠。
  Widget _buildAboutCard(AppPalette palette) {
    final l10n = L10n.current;
    final linkStyle = TextStyle(
      color: palette.brand,
      fontSize: 13,
      fontWeight: FontWeight.w500,
    );
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InfoRow(
            label: l10n.settingsProvider,
            value: l10n.settingsProviderValue,
          ),
          const InfoRow(label: 'App', value: 'Fenmark · Market Data Terminal'),
          InfoRow(
            label: l10n.settingsDataDisclaimer,
            value: l10n.settingsDataDisclaimerValue,
          ),
          const SizedBox(height: AppSpacing.sm),
          InkWell(
            onTap: () => setState(() => _aboutExpanded = !_aboutExpanded),
            borderRadius: AppRadius.smAll,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Row(
                children: [
                  Expanded(
                    child: Text(l10n.settingsDeveloperInfo, style: linkStyle),
                  ),
                  Icon(
                    _aboutExpanded
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    color: palette.brand,
                    size: 18,
                  ),
                ],
              ),
            ),
          ),
          if (_aboutExpanded) ...[
            const SizedBox(height: AppSpacing.xs),
            InfoRow(
              label: l10n.settingsApiBaseUrl,
              value: AppConfig.apiBaseUrl,
            ),
            InfoRow(
              label: l10n.settingsQuoteCache,
              value: l10n.settingsQuoteCacheValue,
            ),
            InfoRow(
              label: l10n.settingsKlineCache,
              value: l10n.settingsKlineCacheValue,
            ),
            const InfoRow(
              label: 'Tech stack',
              value: 'Flutter · Riverpod · fl_chart',
            ),
            InfoRow(
              label: l10n.settingsPrivacy,
              value: l10n.settingsPrivacyValue,
            ),
          ],
        ],
      ),
    );
  }

  /// 外观：主题模式（持久化在 `app_settings.theme_mode`）。
  ///
  /// 选项型设置统一用弹窗（[OptionField]）：设置页不再出现按钮组，
  /// 也避免与 K 线页的筛选控件形态不一致。
  Widget _buildAppearanceCard(AppPalette palette) {
    final l10n = L10n.current;
    final modeAsync = ref.watch(themeModeProvider);
    final mode = modeAsync.valueOrNull ?? ThemeMode.system;
    final accentAsync = ref.watch(themeAccentProvider);
    final accent = accentAsync.valueOrNull ?? AppAccent.blue;
    final languageAsync = ref.watch(appLanguageProvider);
    final language = languageAsync.valueOrNull ?? AppLanguage.system;
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OptionField<AppLanguage>(
            label: l10n.settingsLanguage,
            valueLabel: switch (language) {
              AppLanguage.system => l10n.settingsLanguageSystem,
              AppLanguage.zh => l10n.settingsLanguageZh,
              AppLanguage.en => l10n.settingsLanguageEn,
            },
            selected: language,
            enabled: !languageAsync.isLoading,
            items: [
              OptionItem(
                value: AppLanguage.system,
                label: l10n.settingsLanguageSystem,
              ),
              OptionItem(value: AppLanguage.zh, label: l10n.settingsLanguageZh),
              OptionItem(value: AppLanguage.en, label: l10n.settingsLanguageEn),
            ],
            onChanged: _setLanguage,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.settingsLanguageHint,
            style: TextStyle(color: palette.muted, fontSize: 12, height: 1.6),
          ),
          const SizedBox(height: AppSpacing.md),
          OptionField<ThemeMode>(
            label: l10n.settingsThemeMode,
            valueLabel: switch (mode) {
              ThemeMode.system => l10n.settingsThemeSystem,
              ThemeMode.light => l10n.settingsThemeLight,
              ThemeMode.dark => l10n.settingsThemeDark,
            },
            selected: mode,
            enabled: !modeAsync.isLoading,
            items: [
              OptionItem(
                value: ThemeMode.system,
                label: l10n.settingsThemeSystem,
              ),
              OptionItem(
                value: ThemeMode.light,
                label: l10n.settingsThemeLight,
              ),
              OptionItem(value: ThemeMode.dark, label: l10n.settingsThemeDark),
            ],
            onChanged: _setTheme,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.settingsThemeHint,
            style: TextStyle(color: palette.muted, fontSize: 12, height: 1.6),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            l10n.settingsAccentTitle,
            style: TextStyle(color: palette.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final item in AppAccent.values)
                _AccentOption(
                  accent: item,
                  selected: item == accent,
                  enabled: !accentAsync.isLoading,
                  onTap: () => _setAccent(item),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.settingsAccentHint,
            style: TextStyle(color: palette.muted, fontSize: 12, height: 1.6),
          ),
          const SizedBox(height: AppSpacing.md),
          _SettingSwitch(
            title: l10n.settingsRiseFallTitle,
            subtitle: l10n.settingsRiseFallHint,
            value: ref.watch(riseFallInvertedProvider).valueOrNull ?? false,
            onChanged: _toggleRiseFall,
          ),
        ],
      ),
    );
  }

  Future<void> _toggleRiseFall(bool inverted) async {
    try {
      await ref.read(riseFallInvertedProvider.notifier).setInverted(inverted);
    } on Object {
      if (!mounted) {
        return;
      }
      showAppNotice(
        context,
        L10n.current.settingsColorSaveFailed,
        success: false,
      );
    }
  }

  Future<void> _setLanguage(AppLanguage language) async {
    try {
      await ref.read(appLanguageProvider.notifier).setLanguage(language);
    } on Object {
      if (!mounted) {
        return;
      }
      showAppNotice(
        context,
        L10n.current.settingsLanguageSaveFailed,
        success: false,
      );
    }
  }

  Future<void> _setAccent(AppAccent accent) async {
    try {
      await ref.read(themeAccentProvider.notifier).setAccent(accent);
    } on Object {
      if (!mounted) {
        return;
      }
      showAppNotice(
        context,
        L10n.current.settingsAccentSaveFailed,
        success: false,
      );
    }
  }

  Future<void> _setTheme(ThemeMode mode) async {
    try {
      await ref.read(themeModeProvider.notifier).setMode(mode);
    } on Object {
      if (!mounted) {
        return;
      }
      showAppNotice(
        context,
        L10n.current.settingsThemeSaveFailed,
        success: false,
      );
    }
  }

  /// 网络与刷新：仅 Wi-Fi 刷新（`app_settings.wifi_only_refresh`）与节流模式合并一卡。
  ///
  /// 节流默认关闭；开启后列表图片不自动加载、网页入口直接拦截
  /// （WebView 无法按资源节流，整页不打开最可控）。
  Widget _buildNetworkCard(AppPalette palette) {
    final l10n = L10n.current;
    final wifiOnly = ref.watch(wifiOnlyRefreshProvider).valueOrNull ?? false;
    final throttle = ref.watch(throttleModeProvider).valueOrNull ?? false;
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SettingSwitch(
            title: l10n.settingsWifiOnlyTitle,
            subtitle: l10n.settingsWifiOnlyHint,
            value: wifiOnly,
            onChanged: _toggleWifiOnly,
          ),
          const SizedBox(height: AppSpacing.sm),
          _SettingSwitch(
            title: l10n.settingsThrottleTitle,
            subtitle: l10n.settingsThrottleHint,
            value: throttle,
            onChanged: _toggleThrottle,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.settingsAutoRefreshHint,
            style: TextStyle(color: palette.muted, fontSize: 12, height: 1.6),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleThrottle(bool value) async {
    try {
      await ref.read(throttleModeProvider.notifier).setEnabled(value);
    } on Object {
      if (!mounted) {
        return;
      }
      showAppNotice(context, L10n.current.settingsSaveFailed, success: false);
    }
  }

  Future<void> _toggleWifiOnly(bool value) async {
    try {
      await ref.read(wifiOnlyRefreshProvider.notifier).setEnabled(value);
    } on Object {
      if (!mounted) {
        return;
      }
      showAppNotice(context, L10n.current.settingsSaveFailed, success: false);
    }
  }

  /// 本地全量标的索引：开关 + 构建进度 + 立即重建。
  ///
  /// 全量约 79072 条、8 页拉取；构建完成后搜索优先本地模糊匹配，构建中
  /// 或未开启时搜索继续走接口（见 `searchResultsProvider`）。
  Widget _buildLocalIndexCard(AppPalette palette) {
    final l10n = L10n.current;
    final async = ref.watch(instrumentIndexProvider);
    final state = async.valueOrNull;
    final building = state?.building ?? false;
    final enabled = state?.enabled ?? false;
    final builtAt = state?.builtAtMs;
    final progress = ((state?.progress ?? 0) * 100).clamp(0, 100).round();

    final String status;
    if (async.isLoading) {
      status = l10n.settingsIndexReading;
    } else if (building) {
      status = l10n.settingsIndexBuilding(progress, state?.count ?? 0);
    } else if (builtAt != null) {
      status = l10n.settingsIndexBuilt(
        state?.count ?? 0,
        Fmt.date(DateTime.fromMillisecondsSinceEpoch(builtAt)),
      );
    } else {
      status = l10n.settingsIndexNotBuilt;
    }
    final error = state?.error;

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.settingsIndexHint,
            style: TextStyle(color: palette.muted, fontSize: 12, height: 1.6),
          ),
          const SizedBox(height: AppSpacing.sm),
          _SettingSwitch(
            title: l10n.settingsIndexAutoTitle,
            subtitle: status,
            value: enabled,
            onChanged: building
                ? null
                : (value) => ref
                      .read(instrumentIndexProvider.notifier)
                      .setEnabled(value),
          ),
          if (building) ...[
            const SizedBox(height: AppSpacing.xs),
            ClipRRect(
              borderRadius: AppRadius.pillAll,
              child: LinearProgressIndicator(
                value: (state?.progress ?? 0).clamp(0.0, 1.0),
                minHeight: 4,
                backgroundColor: palette.panel2,
                valueColor: AlwaysStoppedAnimation<Color>(palette.brand),
              ),
            ),
          ],
          if (error != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              error,
              style: TextStyle(color: palette.dangerText, fontSize: 12),
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          Align(
            alignment: Alignment.centerLeft,
            child: AppButton(
              building
                  ? l10n.settingsIndexBuildingLabel
                  : builtAt == null
                  ? l10n.settingsIndexBuild
                  : l10n.settingsIndexRebuild,
              variant: AppButtonVariant.secondary,
              icon: Icons.download_for_offline_outlined,
              loading: building,
              onPressed: building
                  ? null
                  : () =>
                        ref.read(instrumentIndexProvider.notifier).buildIndex(),
            ),
          ),
        ],
      ),
    );
  }

  /// 数据管理：自选 CSV 与整库的导出/导入。
  Widget _buildDataManagementCard(AppPalette palette) {
    final l10n = L10n.current;
    final count =
        ref.watch(watchlistControllerProvider).valueOrNull?.length ?? 0;
    final busy = _exporting || _exportingDb || _importingCsv || _importingDb;
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.settingsDataHint,
            style: TextStyle(color: palette.muted, fontSize: 12, height: 1.6),
          ),
          const SizedBox(height: AppSpacing.md),
          AppButtonWrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.sm,
            children: [
              AppButton(
                _exporting ? l10n.settingsExporting : l10n.settingsExportCsv,
                variant: AppButtonVariant.secondary,
                icon: Icons.file_download_outlined,
                loading: _exporting,
                tooltip: count == 0
                    ? l10n.settingsExportCsvEmptyTooltip
                    : l10n.settingsExportCsvTooltip,
                onPressed: busy || count == 0 ? null : _exportWatchlist,
              ),
              AppButton(
                _importingCsv ? l10n.settingsImporting : l10n.settingsImportCsv,
                variant: AppButtonVariant.secondary,
                icon: Icons.file_upload_outlined,
                loading: _importingCsv,
                tooltip: l10n.settingsImportCsvTooltip,
                onPressed: busy ? null : _importWatchlistCsv,
              ),
              AppButton(
                _exportingDb ? l10n.settingsExporting : l10n.settingsExportDb,
                variant: AppButtonVariant.secondary,
                icon: Icons.storage_rounded,
                loading: _exportingDb,
                tooltip: l10n.settingsExportDbTooltip,
                onPressed: busy ? null : _exportDatabase,
              ),
              AppButton(
                _importingDb ? l10n.settingsImporting : l10n.settingsImportDb,
                variant: AppButtonVariant.secondary,
                icon: Icons.settings_backup_restore_rounded,
                loading: _importingDb,
                tooltip: l10n.settingsImportDbTooltip,
                onPressed: busy ? null : _importDatabase,
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 清空与重置：破坏性操作单独一区，避免与导出按钮挨在一起误触。
  Widget _buildResetCard(AppPalette palette) {
    final l10n = L10n.current;
    final count =
        ref.watch(watchlistControllerProvider).valueOrNull?.length ?? 0;
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.settingsResetHint,
            style: TextStyle(color: palette.muted, fontSize: 12, height: 1.6),
          ),
          const SizedBox(height: AppSpacing.md),
          Align(
            alignment: Alignment.centerLeft,
            child: AppButton(
              l10n.settingsClearWatchlist,
              variant: AppButtonVariant.secondary,
              icon: Icons.playlist_remove_rounded,
              tooltip: count == 0
                  ? l10n.settingsNoWatchlist
                  : l10n.settingsDeleteAllWatchlist,
              onPressed: _clearWatchlist,
            ),
          ),
        ],
      ),
    );
  }

  /// 导出整库：用于备份或拿到电脑上用 SQLite 工具分析。
  Future<void> _exportDatabase() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _exportingDb = true);
    try {
      final temp = await getTemporaryDirectory();
      final tempPath = await ref.read(appDatabaseProvider).exportTo(temp.path);
      final saved = await saveExportAs(
        sourcePath: tempPath,
        fileName: p.basename(tempPath),
        saveDialog: ref.read(exportSaveDialogProvider),
      );
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              L10n.current.settingsDbExported(saved.location, saved.path ?? ''),
            ),
            duration: const Duration(seconds: 6),
          ),
        );
    } on ExportCanceledException {
      return;
    } catch (e) {
      debugPrint('[settings] export database failed: $e');
      if (!mounted) return;
      showAppNotice(
        context,
        L10n.current.settingsDbExportFailed,
        success: false,
      );
    } finally {
      if (mounted) {
        setState(() => _exportingDb = false);
      }
    }
  }

  Future<void> _exportWatchlist() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _exporting = true);
    try {
      final entries = await ref.read(watchlistRepositoryProvider).loadEntries();
      if (entries.isEmpty) {
        if (mounted) {
          showAppNotice(context, L10n.current.settingsWatchlistEmptyExport);
        }
        return;
      }
      final saved = await writeWatchlistCsv(
        entries,
        saveDialog: ref.read(exportSaveDialogProvider),
      );
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              L10n.current.settingsCsvExported(
                entries.length,
                saved.location,
                saved.path ?? '',
              ),
            ),
            duration: const Duration(seconds: 6),
          ),
        );
    } on ExportCanceledException {
      return;
    } catch (e) {
      debugPrint('[settings] export csv failed: $e');
      if (!mounted) return;
      showAppNotice(
        context,
        L10n.current.settingsCsvExportFailed,
        success: false,
      );
    } finally {
      if (mounted) {
        setState(() => _exporting = false);
      }
    }
  }

  /// 导入自选 CSV：读取「代码」列并追加到当前激活分组，跳过已存在代码。
  Future<void> _importWatchlistCsv() async {
    final picked = await ref.read(importFilePickerProvider)(const <String>[
      'csv',
    ]);
    if (picked == null || !mounted) {
      return;
    }
    setState(() => _importingCsv = true);
    try {
      final bytes = await File(picked.path).readAsBytes();
      final parsed = parseWatchlistCsv(utf8.decode(bytes));
      if (parsed.rows.isEmpty) {
        if (!mounted) return;
        final l10n = L10n.current;
        final message = parsed.invalidRows > 0
            ? l10n.settingsCsvNoRowsInvalid(parsed.invalidRows)
            : l10n.settingsCsvNoRows;
        showAppNotice(context, message, success: false);
        return;
      }
      final repository = ref.read(watchlistRepositoryProvider);
      final activeId = (await ref.read(watchlistListsProvider.future)).activeId;
      final result = await applyWatchlistCsv(
        repository: repository,
        parsed: parsed,
        listId: activeId,
      );
      final added = result.added;
      final skipped = result.skippedExisting;
      if (added > 0) {
        ref.invalidate(watchlistControllerProvider);
        ref.invalidate(watchlistListsProvider);
        ref.invalidate(watchlistGroupsProvider);
        ref.invalidate(watchlistAllEntriesProvider);
      }
      if (!mounted) return;
      final l10n = L10n.current;
      final parts = <String>[l10n.settingsCsvAdded(added)];
      if (skipped > 0) parts.add(l10n.settingsCsvSkipped(skipped));
      if (parsed.duplicateRows > 0) {
        parts.add(l10n.settingsCsvDuplicates(parsed.duplicateRows));
      }
      if (parsed.invalidRows > 0) {
        parts.add(l10n.settingsCsvInvalid(parsed.invalidRows));
      }
      showAppNotice(
        context,
        parts.join(l10n.settingsCsvSeparator),
        success: added > 0,
      );
    } catch (error) {
      debugPrint('[settings] import csv failed: $error');
      if (!mounted) return;
      final message = error is FormatException
          ? error.message
          : L10n.current.settingsCsvImportFailed;
      showAppNotice(context, message, success: false);
    } finally {
      if (mounted) {
        setState(() => _importingCsv = false);
      }
    }
  }

  /// 导入整库备份：二次确认后替换本机数据库并重新加载依赖它的状态。
  Future<void> _importDatabase() async {
    final picked = await ref.read(importFilePickerProvider)(const <String>[
      'db',
    ]);
    if (picked == null || !mounted) {
      return;
    }
    final confirmed = await showAppConfirmDialog(
      context: context,
      title: L10n.current.settingsImportDbTitle,
      message: L10n.current.settingsImportDbConfirm(picked.name),
      confirmLabel: L10n.current.settingsOverwriteImport,
      danger: true,
    );
    if (!confirmed || !mounted) {
      return;
    }
    setState(() => _importingDb = true);
    try {
      await ref.read(appDatabaseProvider).importFrom(picked.path);
      await _reloadAfterDbImport();
      if (!mounted) return;
      showAppNotice(context, L10n.current.settingsDbImported);
    } on DatabaseImportException catch (error) {
      if (!mounted) return;
      showAppNotice(context, error.message, success: false);
    } catch (error) {
      debugPrint('[settings] import database failed: $error');
      if (!mounted) return;
      showAppNotice(
        context,
        L10n.current.settingsDbImportFailed,
        success: false,
      );
    } finally {
      if (mounted) {
        setState(() => _importingDb = false);
      }
    }
  }

  /// 整库替换后让所有依赖 `app_settings` / 自选 / 缓存的 provider 重新读库。
  Future<void> _reloadAfterDbImport() async {
    ref.invalidate(settingsStoreProvider);
    ref.invalidate(themeModeProvider);
    ref.invalidate(themeAccentProvider);
    ref.invalidate(appLanguageProvider);
    ref.invalidate(riseFallInvertedProvider);
    ref.invalidate(wifiOnlyRefreshProvider);
    ref.invalidate(throttleModeProvider);
    ref.invalidate(instrumentIndexProvider);
    ref.invalidate(cacheStatsProvider);
    ref.invalidate(watchlistListsProvider);
    ref.invalidate(watchlistControllerProvider);
    ref.invalidate(watchlistGroupsProvider);
    ref.invalidate(watchlistCollapsedProvider);
    ref.invalidate(watchlistAllEntriesProvider);
    ref.invalidate(klineIndicatorSettingsProvider);
    ref.invalidate(klineComparePrefsProvider);
    ref.invalidate(newsMarksProvider);
    _lastCheckLoaded = false;
    await _loadLastCheckAt();
  }

  Future<void> _testConnection() async {
    final token = ref.read(apiTokenControllerProvider).valueOrNull;
    if (token == null) {
      setState(
        () => _probe = _ProbeResult.failure(L10n.current.settingsApiKeyMissing),
      );
      return;
    }

    setState(() => _testing = true);
    final stopwatch = Stopwatch()..start();
    var result = _ProbeResult.failure(L10n.current.settingsTestFailed);
    try {
      await ref.read(hithinkClientProvider).searchTickers('600519', limit: 1);
      result = _ProbeResult.success(stopwatch.elapsedMilliseconds);
    } on AppException catch (e) {
      result = _ProbeResult.failure(e.error.userMessage);
    } catch (_) {
      result = _ProbeResult.failure(L10n.current.settingsTestFailed);
    } finally {
      stopwatch.stop();
    }

    if (!mounted) {
      return;
    }
    setState(() {
      _testing = false;
      _probe = result;
    });
    await _recordLastCheckAt();
  }

  /// 无论成败都记录最近一次测试时间；写库失败不影响本次测试结论。
  Future<void> _recordLastCheckAt() async {
    final now = DateTime.now();
    setState(() {
      _lastCheckAt = now;
      _lastCheckLoaded = true;
    });
    try {
      await SettingsStore(ref.read(appDatabaseProvider))
          .writeLastTokenCheckAt(now);
    } catch (_) {
      // 时间戳仅用于展示，失败静默降级。
    }
  }

  /// 读取历史校验时间；无记录或读库失败都降级为「暂无记录」。
  Future<void> _loadLastCheckAt() async {
    DateTime? at;
    try {
      at = await SettingsStore(ref.read(appDatabaseProvider))
          .readLastTokenCheckAt();
    } catch (_) {
      at = null;
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _lastCheckAt = at;
      _lastCheckLoaded = true;
    });
  }

  /// 本地缓存卡片：行数统计 + 全量/分表清理。
  Widget _buildCacheBody(
    BuildContext context,
    WidgetRef ref,
    AppPalette palette,
  ) {
    final l10n = L10n.current;
    final stats = ref.watch(cacheStatsProvider);
    final data = stats.valueOrNull;
    final hasQuotes = (data?.quoteCount ?? 0) > 0;
    final hasBars = (data?.barCount ?? 0) > 0;
    final hintStyle = TextStyle(
      color: palette.muted,
      fontSize: 12,
      height: 1.6,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.settingsCacheHint(AppConfig.cacheRetentionDays),
          style: hintStyle,
        ),
        const SizedBox(height: AppSpacing.sm),
        if (data != null) ...[
          InfoRow(
            label: l10n.settingsQuoteSnapshot,
            value: l10n.settingsQuoteCount(data.quoteCount),
          ),
          InfoRow(
            label: l10n.settingsKline,
            value: l10n.settingsBarCount(data.barCount),
          ),
          InfoRow(
            label: l10n.settingsDbSize,
            value: _formatBytes(data.dbBytes),
          ),
          InfoRow(
            label: l10n.settingsLastWrite,
            value: data.updatedAt == null
                ? '—'
                : Fmt.fullDateTime(data.updatedAt),
          ),
        ] else if (stats.hasError)
          Text(l10n.settingsCacheStatsFailed, style: hintStyle)
        else
          Text(l10n.settingsCacheStatsLoading, style: hintStyle),
        const SizedBox(height: AppSpacing.md),
        AppButtonWrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            AppButton(
              l10n.settingsClearCache,
              variant: AppButtonVariant.secondary,
              icon: Icons.delete_outline_rounded,
              onPressed: () => _clearCache(context, ref),
            ),
            AppButton(
              l10n.settingsClearQuotesOnly,
              variant: AppButtonVariant.text,
              tooltip: hasQuotes ? null : l10n.settingsNoQuoteSnapshot,
              onPressed: hasQuotes
                  ? () => _clearCachePart(context, ref, true)
                  : null,
            ),
            AppButton(
              l10n.settingsClearBarsOnly,
              variant: AppButtonVariant.text,
              tooltip: hasBars ? null : l10n.settingsNoBarCache,
              onPressed: hasBars
                  ? () => _clearCachePart(context, ref, false)
                  : null,
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _clearCache(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(quoteRepositoryProvider).clearCache();
      ref.invalidate(cacheStatsProvider);
      if (!context.mounted) return;
      showAppNotice(context, L10n.current.settingsCacheCleared);
    } catch (_) {
      if (!context.mounted) return;
      showAppNotice(context, L10n.current.settingsClearFailed, success: false);
    }
  }

  /// [quotes] 为 true 时只清行情快照，否则只清 K 线。
  Future<void> _clearCachePart(
    BuildContext context,
    WidgetRef ref,
    bool quotes,
  ) async {
    try {
      final repository = ref.read(quoteRepositoryProvider);
      if (quotes) {
        await repository.clearQuotes();
      } else {
        await repository.clearBars();
      }
      ref.invalidate(cacheStatsProvider);
      if (!context.mounted) return;
      showAppNotice(
        context,
        quotes
            ? L10n.current.settingsQuotesCleared
            : L10n.current.settingsBarsCleared,
      );
    } catch (_) {
      if (!context.mounted) return;
      showAppNotice(context, L10n.current.settingsClearFailed, success: false);
    }
  }

  /// 清空自选：二次确认 → 删库 → 让自选列表 provider 重新加载。
  ///
  /// 数量从 controller 状态里读，保证弹窗文案与用户当前看到的一致；
  /// 删库后必须 invalidate，否则其它页面仍持有旧列表的内存缓存。
  Future<void> _clearWatchlist() async {
    final count =
        ref.read(watchlistControllerProvider).valueOrNull?.length ?? 0;
    if (count == 0) {
      showAppNotice(context, L10n.current.settingsWatchlistAlreadyEmpty);
      return;
    }

    final confirmed = await showAppConfirmDialog(
      context: context,
      title: L10n.current.settingsClearWatchlist,
      message: L10n.current.settingsClearWatchlistMessage(count),
      confirmLabel: L10n.current.settingsClearConfirm,
    );
    if (!confirmed || !mounted) {
      return;
    }

    try {
      await ref.read(watchlistRepositoryProvider).clearAll();
      ref.invalidate(watchlistControllerProvider);
      if (!mounted) {
        return;
      }
      showAppNotice(context, L10n.current.settingsWatchlistCleared);
    } catch (_) {
      if (!mounted) {
        return;
      }
      showAppNotice(
        context,
        L10n.current.settingsClearWatchlistFailed,
        success: false,
      );
    }
  }
}

/// 一次连接测试结果，仅驻留页面内存（切页即失效）。
class _ProbeResult {
  const _ProbeResult.success(this.elapsedMs) : ok = true, message = '';

  const _ProbeResult.failure(this.message) : ok = false, elapsedMs = null;

  final bool ok;
  final int? elapsedMs;
  final String message;
}

/// 设置项开关：左侧标题 + 说明，右侧 Switch；禁用时整行不可点。
class _SettingSwitch extends StatelessWidget {
  const _SettingSwitch({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: palette.text,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  color: palette.muted,
                  fontSize: 12,
                  height: 1.6,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Switch(value: value, onChanged: onChanged),
      ],
    );
  }
}

/// 主题色行内色点：色块 + 名称，选中态用 brandSoft 底 + brand 边框。
class _AccentOption extends StatelessWidget {
  const _AccentOption({
    required this.accent,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final AppAccent accent;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final fg = selected ? palette.brand : palette.textSecondary;
    return Semantics(
      button: true,
      selected: selected,
      label: L10n.current.settingsAccentSemantics(accent.label),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: AppRadius.pillAll,
        child: AnimatedContainer(
          duration: AppMotion.short,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm - 2,
          ),
          decoration: BoxDecoration(
            color: selected ? palette.brandSoft : palette.panel2,
            borderRadius: AppRadius.pillAll,
            border: Border.all(color: selected ? palette.brand : palette.line),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: accent.seed,
                  shape: BoxShape.circle,
                  border: Border.all(color: palette.line),
                ),
              ),
              const SizedBox(width: AppSpacing.xs + 2),
              Text(
                accent.label,
                style: TextStyle(
                  color: fg,
                  fontSize: 13,
                  height: 1.2,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 1024 进制字节格式化（B / KB / MB），用于展示本地数据库占用。
String _formatBytes(int bytes) {
  if (bytes <= 0) return '0 B';
  if (bytes < 1024) return '$bytes B';
  final kb = bytes / 1024;
  if (kb < 1024) return '${kb.toStringAsFixed(1)} KB';
  return '${(kb / 1024).toStringAsFixed(1)} MB';
}
