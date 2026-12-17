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
import '../application/color_prefs.dart';
import '../application/refresh_prefs.dart';
import '../application/settings_providers.dart';
import '../application/throttle_prefs.dart';
import '../application/theme_accent_controller.dart';
import '../application/theme_mode_controller.dart';
import '../application/instrument_index_controller.dart';
import '../data/settings_store.dart';
import '../data/export_saver.dart';
import '../data/import_picker.dart';
import '../data/watchlist_csv.dart';
import '../../../shared/widgets/top_toast.dart';
import '../../../shared/widgets/app_dialog.dart';
import '../../../shared/widgets/max_content_width.dart';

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
    final tokenAsync = ref.watch(apiTokenControllerProvider);
    final token = tokenAsync.valueOrNull;
    final tokenLoading = tokenAsync.isLoading && !tokenAsync.hasValue;
    final masked = tokenLoading
        ? '读取中…'
        : token == null
        ? '未配置'
        : Redact.apiKey(token);

    return Scaffold(
      appBar: const TabAppBar(title: '设置', showSearch: false),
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
              '账户与连接',
              trailing: AppButton(
                token == null ? '去配置' : '更换',
                variant: AppButtonVariant.text,
                onPressed: tokenLoading
                    ? null
                    : () => context.push('/settings/token'),
              ),
            ),
            _buildAccountCard(context, palette, token, masked, tokenLoading),
            const SizedBox(height: AppSpacing.lg),
            _sectionHeader('显示与外观'),
            _buildAppearanceCard(palette),
            const SizedBox(height: AppSpacing.lg),
            _sectionHeader('网络与刷新'),
            _buildNetworkCard(palette),
            const SizedBox(height: AppSpacing.lg),
            _sectionHeader('本地缓存'),
            SectionCard(child: _buildCacheBody(context, ref, palette)),
            const SizedBox(height: AppSpacing.md),
            _sectionHeader('本地全量 thscode 索引'),
            _buildLocalIndexCard(palette),
            const SizedBox(height: AppSpacing.lg),
            _sectionHeader('数据管理'),
            _buildDataManagementCard(palette),
            const SizedBox(height: AppSpacing.lg),
            _sectionHeader('清空与重置'),
            _buildResetCard(palette),
            const SizedBox(height: AppSpacing.lg),
            _sectionHeader('关于'),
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
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: AppTextStyles.sheetTitle.copyWith(color: palette.text),
            ),
          ),
          ?trailing,
        ],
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
            label: '最近测试时间',
            value: !_lastCheckLoaded
                ? '读取中…'
                : _lastCheckAt == null
                ? '暂无记录'
                : Fmt.fullDateTime(_lastCheckAt),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AppButton(
                _testing ? '正在测试…' : '测试连接',
                variant: AppButtonVariant.secondary,
                icon: Icons.network_check_rounded,
                loading: _testing,
                onPressed: tokenLoading ? null : _testConnection,
              ),
              if (probe != null)
                Text(
                  probe.ok ? '接口正常 · ${probe.elapsedMs} ms' : probe.message,
                  style: TextStyle(color: resultColor, fontSize: 12),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '仅存本机加密存储，请求时通过 X-api-key 头透传，不写日志、不上传。',
            style: TextStyle(color: palette.muted, fontSize: 12, height: 1.5),
          ),
        ],
      ),
    );
  }

  /// 关于：首屏保留数据源、版本与免责；开发者信息与缓存口径折叠。
  Widget _buildAboutCard(AppPalette palette) {
    final linkStyle = TextStyle(
      color: palette.brand,
      fontSize: 13,
      fontWeight: FontWeight.w500,
    );
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const InfoRow(label: '提供方', value: '同花顺金融数据接口'),
          const InfoRow(label: '应用', value: 'Fenmark · Market Data Terminal'),
          const InfoRow(label: '版本', value: '${AppConfig.appVersion} (MVP)'),
          const InfoRow(label: '数据免责', value: '仅供参考，不构成投资建议；Fenmark 为独立产品，非官方'),
          const SizedBox(height: AppSpacing.sm),
          InkWell(
            onTap: () => setState(() => _aboutExpanded = !_aboutExpanded),
            borderRadius: AppRadius.smAll,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Row(
                children: [
                  Expanded(child: Text('开发者信息与缓存口径', style: linkStyle)),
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
            const InfoRow(label: '接口地址', value: AppConfig.apiBaseUrl),
            const InfoRow(label: '行情缓存', value: '盘中 30s / 盘后 5min'),
            const InfoRow(label: 'K 线缓存', value: '1 天'),
            const InfoRow(label: '技术栈', value: 'Flutter · Riverpod · fl_chart'),
            const InfoRow(label: '隐私', value: 'API Key 仅存本机，不采集个人数据'),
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
    final modeAsync = ref.watch(themeModeProvider);
    final mode = modeAsync.valueOrNull ?? ThemeMode.system;
    final accentAsync = ref.watch(themeAccentProvider);
    final accent = accentAsync.valueOrNull ?? AppAccent.blue;
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OptionField<ThemeMode>(
            label: '主题模式',
            valueLabel: switch (mode) {
              ThemeMode.system => '跟随系统',
              ThemeMode.light => '浅色',
              ThemeMode.dark => '深色',
            },
            selected: mode,
            enabled: !modeAsync.isLoading,
            items: const [
              OptionItem(value: ThemeMode.system, label: '跟随系统'),
              OptionItem(value: ThemeMode.light, label: '浅色'),
              OptionItem(value: ThemeMode.dark, label: '深色'),
            ],
            onChanged: _setTheme,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '跟随系统会随系统深色模式切换；浅色 / 深色只影响本应用。',
            style: TextStyle(color: palette.muted, fontSize: 12, height: 1.6),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            '主题色',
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
            '只替换品牌色（按钮 / 选中态 / 链接），涨跌色与图表色不随主题色变化。',
            style: TextStyle(color: palette.muted, fontSize: 12, height: 1.6),
          ),
          const SizedBox(height: AppSpacing.md),
          _SettingSwitch(
            title: '国际配色（绿涨红跌）',
            subtitle: '默认 A 股惯例「红涨绿跌」；打开后上涨为绿色、下跌为红色，只影响本机显示。',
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
      showAppNotice(context, '配色保存失败，请重试', success: false);
    }
  }

  Future<void> _setAccent(AppAccent accent) async {
    try {
      await ref.read(themeAccentProvider.notifier).setAccent(accent);
    } on Object {
      if (!mounted) {
        return;
      }
      showAppNotice(context, '主题色保存失败，请重试', success: false);
    }
  }

  Future<void> _setTheme(ThemeMode mode) async {
    try {
      await ref.read(themeModeProvider.notifier).setMode(mode);
    } on Object {
      if (!mounted) {
        return;
      }
      showAppNotice(context, '主题保存失败，请重试', success: false);
    }
  }

  /// 网络与刷新：仅 Wi-Fi 刷新（`app_settings.wifi_only_refresh`）与节流模式合并一卡。
  ///
  /// 节流默认关闭；开启后列表图片不自动加载、网页入口直接拦截
  /// （WebView 无法按资源节流，整页不打开最可控）。
  Widget _buildNetworkCard(AppPalette palette) {
    final wifiOnly = ref.watch(wifiOnlyRefreshProvider).valueOrNull ?? false;
    final throttle = ref.watch(throttleModeProvider).valueOrNull ?? false;
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SettingSwitch(
            title: '仅 Wi-Fi 刷新',
            subtitle:
                '打开后，下拉刷新与市场页手动刷新在移动网络下跳过（Wi-Fi / 以太网不受影响）；'
                '交易时段自动刷新不受此开关限制。',
            value: wifiOnly,
            onChanged: _toggleWifiOnly,
          ),
          const SizedBox(height: AppSpacing.sm),
          _SettingSwitch(
            title: '节流模式（默认关闭）',
            subtitle:
                '开启后：资讯/自选列表封面与配图不自动下载（点按单张才加载），'
                '网页文章不再在 App 内打开。行情与 K 线不受影响。',
            value: throttle,
            onChanged: _toggleThrottle,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '自动刷新：市场页、指数总览、指数成分股与自选页在交易时段每 10 秒刷新一次行情'
            '（指数总览仅刷新当前板块；自选仅刷新有行情接口的类型）；'
            '盘后不发请求。',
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
      showAppNotice(context, '保存失败，请稍后重试', success: false);
    }
  }

  Future<void> _toggleWifiOnly(bool value) async {
    try {
      await ref.read(wifiOnlyRefreshProvider.notifier).setEnabled(value);
    } on Object {
      if (!mounted) {
        return;
      }
      showAppNotice(context, '保存失败，请稍后重试', success: false);
    }
  }

  /// 本地全量标的索引：开关 + 构建进度 + 立即重建。
  ///
  /// 全量约 79072 条、8 页拉取；构建完成后搜索优先本地模糊匹配，构建中
  /// 或未开启时搜索继续走接口（见 `searchResultsProvider`）。
  Widget _buildLocalIndexCard(AppPalette palette) {
    final async = ref.watch(instrumentIndexProvider);
    final state = async.valueOrNull;
    final building = state?.building ?? false;
    final enabled = state?.enabled ?? false;
    final builtAt = state?.builtAtMs;
    final progress = ((state?.progress ?? 0) * 100).clamp(0, 100).round();

    final String status;
    if (async.isLoading) {
      status = '读取状态…';
    } else if (building) {
      status = '构建中 $progress% · ${state?.count ?? 0} 条';
    } else if (builtAt != null) {
      status =
          '已建立 ${state?.count ?? 0} 条 · '
          '${Fmt.date(DateTime.fromMillisecondsSinceEpoch(builtAt))}';
    } else {
      status = '未建立（搜索仍走接口）';
    }
    final error = state?.error;

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '把全部 ~79072 个 thscode（股票/指数/基金…）缓存到本机，搜索时优先本地'
            '模糊匹配：离线可用、不受接口限流影响。构建约需 1–2 分钟，期间搜索仍走'
            '接口，完成后自动生效。',
            style: TextStyle(color: palette.muted, fontSize: 12, height: 1.6),
          ),
          const SizedBox(height: AppSpacing.sm),
          _SettingSwitch(
            title: '闲时自动构建（7 天刷新一次）',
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
                  ? '构建中…'
                  : builtAt == null
                  ? '立即构建'
                  : '重新构建',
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
    final count =
        ref.watch(watchlistControllerProvider).valueOrNull?.length ?? 0;
    final busy = _exporting || _exportingDb || _importingCsv || _importingDb;
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '导出 CSV 会保存到系统「下载」目录，含 BOM，Excel 直接打开不乱码；'
            '导入 CSV 只读取「代码」列（名称列可选），会加入当前自选分组；'
            '导出数据库为整库备份（自选、行情缓存与设置，不含 API Key），'
            '导入数据库会覆盖本机全部数据。',
            style: TextStyle(color: palette.muted, fontSize: 12, height: 1.6),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.sm,
            children: [
              AppButton(
                _exporting ? '导出中…' : '导出 CSV',
                variant: AppButtonVariant.secondary,
                icon: Icons.file_download_outlined,
                loading: _exporting,
                tooltip: count == 0 ? '自选为空，暂无导出的数据' : '导出自选股行情',
                onPressed: busy || count == 0 ? null : _exportWatchlist,
              ),
              AppButton(
                _importingCsv ? '导入中…' : '导入 CSV',
                variant: AppButtonVariant.secondary,
                icon: Icons.file_upload_outlined,
                loading: _importingCsv,
                tooltip: '从 CSV 导入自选代码到当前分组',
                onPressed: busy ? null : _importWatchlistCsv,
              ),
              AppButton(
                _exportingDb ? '导出中…' : '导出数据库',
                variant: AppButtonVariant.secondary,
                icon: Icons.storage_rounded,
                loading: _exportingDb,
                tooltip: '把本机 SQLite 数据库（自选/行情缓存/settings）整库导出',
                onPressed: busy ? null : _exportDatabase,
              ),
              AppButton(
                _importingDb ? '导入中…' : '导入数据库',
                variant: AppButtonVariant.secondary,
                icon: Icons.settings_backup_restore_rounded,
                loading: _importingDb,
                tooltip: '用本应用导出的数据库备份覆盖本机数据',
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
    final count =
        ref.watch(watchlistControllerProvider).valueOrNull?.length ?? 0;
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '清空自选会删除本机全部自选记录（不影响行情缓存与设置），需二次确认。',
            style: TextStyle(color: palette.muted, fontSize: 12, height: 1.6),
          ),
          const SizedBox(height: AppSpacing.md),
          Align(
            alignment: Alignment.centerLeft,
            child: AppButton(
              '清空自选',
              variant: AppButtonVariant.secondary,
              icon: Icons.playlist_remove_rounded,
              tooltip: count == 0 ? '暂无自选股' : '删除全部自选',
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
      final saved = await saveExportToUserFolder(
        sourcePath: tempPath,
        fileName: p.basename(tempPath),
        mimeType: 'application/x-sqlite3',
      );
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('数据库已导出到${saved.location}\n${saved.path ?? ''}'),
            duration: const Duration(seconds: 6),
          ),
        );
    } catch (e) {
      debugPrint('[settings] export database failed: $e');
      if (!mounted) return;
      showAppNotice(context, '导出数据库失败，请稍后重试', success: false);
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
          showAppNotice(context, '自选列表已为空，没有需要导出的内容');
        }
        return;
      }
      final saved = await writeWatchlistCsv(entries);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              '已导出 ${entries.length} 只自选股到${saved.location}\n${saved.path ?? ''}',
            ),
            duration: const Duration(seconds: 6),
          ),
        );
    } catch (e) {
      debugPrint('[settings] export csv failed: $e');
      if (!mounted) return;
      showAppNotice(context, '导出失败，请稍后重试', success: false);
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
        final detail = parsed.invalidRows > 0
            ? '（${parsed.invalidRows} 行代码格式无效）'
            : '';
        showAppNotice(context, 'CSV 中没有可导入的自选代码$detail', success: false);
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
      final parts = <String>['已导入 $added 只自选'];
      if (skipped > 0) parts.add('跳过已存在 $skipped 只');
      if (parsed.duplicateRows > 0) {
        parts.add('文件内重复 ${parsed.duplicateRows} 行');
      }
      if (parsed.invalidRows > 0) parts.add('无效 ${parsed.invalidRows} 行');
      showAppNotice(context, parts.join('，'), success: added > 0);
    } catch (error) {
      debugPrint('[settings] import csv failed: $error');
      if (!mounted) return;
      final message = error is FormatException
          ? error.message
          : '导入 CSV 失败，请确认文件格式';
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
      title: '导入数据库',
      message:
          '将用「${picked.name}」覆盖本机全部数据（自选、行情缓存与设置，'
          '不含 API Key），无法撤销。导入前建议先导出当前数据库。',
      confirmLabel: '覆盖导入',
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
      showAppNotice(context, '数据库导入成功');
    } on DatabaseImportException catch (error) {
      if (!mounted) return;
      showAppNotice(context, error.message, success: false);
    } catch (error) {
      debugPrint('[settings] import database failed: $error');
      if (!mounted) return;
      showAppNotice(context, '导入数据库失败，请确认文件是本应用的数据库备份', success: false);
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
        () => _probe = const _ProbeResult.failure('未配置 API Key，请先保存后再测试'),
      );
      return;
    }

    setState(() => _testing = true);
    final stopwatch = Stopwatch()..start();
    var result = const _ProbeResult.failure('测试失败，请稍后重试');
    try {
      await ref.read(hithinkClientProvider).searchTickers('600519', limit: 1);
      result = _ProbeResult.success(stopwatch.elapsedMilliseconds);
    } on AppException catch (e) {
      result = _ProbeResult.failure(e.error.userMessage);
    } catch (_) {
      result = const _ProbeResult.failure('测试失败，请稍后重试');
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
          '行情快照、K 线等缓存保留 ${AppConfig.cacheRetentionDays} 天；'
          '清除后再次打开会重新请求接口。',
          style: hintStyle,
        ),
        const SizedBox(height: AppSpacing.sm),
        if (data != null) ...[
          InfoRow(label: '行情快照', value: '${data.quoteCount} 条'),
          InfoRow(label: 'K 线', value: '${data.barCount} 根'),
          InfoRow(label: '数据库占用', value: _formatBytes(data.dbBytes)),
          InfoRow(
            label: '最近写入',
            value: data.updatedAt == null
                ? '—'
                : Fmt.fullDateTime(data.updatedAt),
          ),
        ] else if (stats.hasError)
          Text('缓存统计失败', style: hintStyle)
        else
          Text('正在统计…', style: hintStyle),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            AppButton(
              '清除缓存',
              variant: AppButtonVariant.secondary,
              icon: Icons.delete_outline_rounded,
              onPressed: () => _clearCache(context, ref),
            ),
            AppButton(
              '仅清行情',
              variant: AppButtonVariant.text,
              tooltip: hasQuotes ? null : '暂无行情快照',
              onPressed: hasQuotes
                  ? () => _clearCachePart(context, ref, true)
                  : null,
            ),
            AppButton(
              '仅清 K 线',
              variant: AppButtonVariant.text,
              tooltip: hasBars ? null : '暂无 K 线缓存',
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
      showAppNotice(context, '缓存已清除');
    } catch (_) {
      if (!context.mounted) return;
      showAppNotice(context, '清除失败，请重试', success: false);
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
      showAppNotice(context, quotes ? '行情快照已清除' : 'K 线缓存已清除');
    } catch (_) {
      if (!context.mounted) return;
      showAppNotice(context, '清除失败，请重试', success: false);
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
      showAppNotice(context, '自选列表已为空');
      return;
    }

    final confirmed = await showAppConfirmDialog(
      context: context,
      title: '清空自选',
      message: '将删除全部 $count 只自选股，不可撤销。',
      confirmLabel: '清空',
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
      showAppNotice(context, '已清空自选');
    } catch (_) {
      if (!mounted) {
        return;
      }
      showAppNotice(context, '清空失败，请重试', success: false);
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
                  height: 1.5,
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
      label: '主题色 ${accent.label}',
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
