import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';

import '../../../app/app_shell.dart';
import '../../../core/config/app_config.dart';
import '../../../core/di/providers.dart';
import '../../../core/error/app_error.dart';
import '../../../core/security/redact.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/option_sheet.dart';
import '../../../shared/widgets/quote_widgets.dart';
import '../../../shared/widgets/state_views.dart';
import '../../watchlist/application/watchlist_providers.dart';
import '../application/cache_stats_provider.dart';
import '../application/color_prefs.dart';
import '../application/refresh_prefs.dart';
import '../application/throttle_prefs.dart';
import '../application/theme_mode_controller.dart';
import '../application/instrument_index_controller.dart';
import '../data/settings_store.dart';
import '../data/watchlist_csv.dart';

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

  /// CSV 导出进行中（写文件是 IO，按钮期间禁止重复点击）。
  bool _exportingDb = false;
  bool _exporting = false;

  /// 上一次测试结果；失败时保留，便于对照重试。
  _ProbeResult? _probe;

  bool _lastCheckLoaded = false;
  DateTime? _lastCheckAt;

  @override
  void initState() {
    super.initState();
    _loadLastCheckAt();
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final token = ref.watch(apiTokenControllerProvider).valueOrNull;
    final masked = token == null ? '未配置' : Redact.apiKey(token);

    return Scaffold(
      appBar: const TabAppBar(title: '设置', showSearch: false),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.md,
          AppSpacing.page,
          AppSpacing.xxl,
        ),
        children: [
          SectionCard(
            title: 'API Key',
            trailing: TextButton(
              onPressed: () => context.push('/settings/token'),
              child: Text(token == null ? '去配置' : '更换'),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  masked,
                  style: TextStyle(
                    color: palette.text,
                    fontSize: 14,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                InfoRow(
                  label: '最后校验时间',
                  value: !_lastCheckLoaded
                      ? '读取中…'
                      : _lastCheckAt == null
                      ? '暂无记录'
                      : Fmt.fullDateTime(_lastCheckAt),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  '仅保存在本机加密存储（flutter_secure_storage），不写入日志、'
                  '不上传第三方；请求时通过 X-api-key 头透传。',
                  style: TextStyle(
                    color: palette.muted,
                    fontSize: 12,
                    height: 1.6,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _buildConnectionCard(palette),
          const SizedBox(height: AppSpacing.md),
          _buildAppearanceCard(palette),
          const SizedBox(height: AppSpacing.md),
          _buildDataManagementCard(palette),
          _buildLocalIndexCard(palette),
          const SizedBox(height: AppSpacing.md),
          SectionCard(
            title: '数据源',
            child: Column(
              children: [
                InfoRow(label: '接口地址', value: AppConfig.apiBaseUrl),
                const InfoRow(label: '提供方', value: '同花顺金融数据接口'),
                const InfoRow(label: '行情缓存', value: '盘中 30s / 盘后 5min'),
                const InfoRow(label: 'K 线缓存', value: '1 天'),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SectionCard(
            title: '本地缓存',
            child: _buildCacheBody(context, ref, palette),
          ),
          const SizedBox(height: AppSpacing.md),
          _buildRefreshPolicyCard(palette),
          const SizedBox(height: AppSpacing.md),
          _buildThrottleCard(palette),
          const SizedBox(height: AppSpacing.md),
          SectionCard(
            title: '关于',
            child: Column(
              children: [
                const InfoRow(
                  label: '版本',
                  value: '${AppConfig.appVersion} (MVP)',
                ),
                const InfoRow(
                  label: '技术栈',
                  value: 'Flutter · Riverpod · fl_chart',
                ),
                const InfoRow(label: '数据免责', value: '仅供参考，不构成投资建议'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 连接状态：用最小搜索请求验证当前 Key，结果行内展示（失败不弹全屏）。
  Widget _buildConnectionCard(AppPalette palette) {
    final probe = _probe;
    final Color resultColor = probe == null
        ? palette.muted
        : probe.ok
        ? palette
              .down // A 股「跌绿」即语义上的成功色，仓库内唯一绿色 token
        : palette.up;

    return SectionCard(
      title: '连接状态',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '调用轻量搜索接口（600519）验证 Key 是否可用；测试不会修改已保存的 Key。',
            style: TextStyle(color: palette.muted, fontSize: 12, height: 1.6),
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            onPressed: _testing ? null : _testConnection,
            icon: _testing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.network_check_rounded, size: 18),
            label: Text(_testing ? '正在测试…' : '测试连接'),
          ),
          if (probe != null) ...[
            const SizedBox(height: AppSpacing.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  probe.ok
                      ? Icons.check_circle_rounded
                      : Icons.error_outline_rounded,
                  size: 16,
                  color: resultColor,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    probe.ok ? '接口正常 · ${probe.elapsedMs} ms' : probe.message,
                    style: TextStyle(
                      color: resultColor,
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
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
    final modeAsync = ref.watch(themeModeProvider);
    final mode = modeAsync.valueOrNull ?? ThemeMode.system;
    return SectionCard(
      title: '外观',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('主题模式', style: TextStyle(color: palette.text, fontSize: 14)),
          const SizedBox(height: AppSpacing.sm),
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
            '跟随系统会随手机的深色模式切换；浅色 / 深色只影响本应用。',
            style: TextStyle(color: palette.muted, fontSize: 12, height: 1.6),
          ),
          const SizedBox(height: AppSpacing.sm),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: ref.watch(riseFallInvertedProvider).valueOrNull ?? false,
            onChanged: _toggleRiseFall,
            title: Text(
              '国际配色（绿涨红跌）',
              style: TextStyle(color: palette.text, fontSize: 14),
            ),
            subtitle: Text(
              '默认 A 股惯例「红涨绿跌」；打开后上涨为绿色、下跌为红色，只影响本机显示。',
              style: TextStyle(color: palette.muted, fontSize: 12, height: 1.5),
            ),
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
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('配色保存失败，请重试')));
    }
  }

  Future<void> _setTheme(ThemeMode mode) async {
    try {
      await ref.read(themeModeProvider.notifier).setMode(mode);
    } on Object {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('主题保存失败，请重试')));
    }
  }

  /// 刷新策略：仅 Wi-Fi 刷新开关（持久化在 `app_settings.wifi_only_refresh`）。
  Widget _buildRefreshPolicyCard(AppPalette palette) {
    final wifiOnly = ref.watch(wifiOnlyRefreshProvider).valueOrNull ?? false;
    return SectionCard(
      title: '刷新策略',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: wifiOnly,
            onChanged: _toggleWifiOnly,
            title: Text(
              '仅 Wi-Fi 刷新',
              style: TextStyle(color: palette.text, fontSize: 14),
            ),
            subtitle: Text(
              '打开后，自动刷新与下拉刷新在移动网络下跳过（Wi-Fi / 以太网不受影响）。',
              style: TextStyle(color: palette.muted, fontSize: 12, height: 1.5),
            ),
          ),
          Text(
            '自动刷新：交易时段每 30 秒一次；盘后不发请求，避免无意义的流量与额度消耗。',
            style: TextStyle(color: palette.muted, fontSize: 12, height: 1.6),
          ),
        ],
      ),
    );
  }

  /// 网络节流：默认关闭；开启后列表图片不自动加载、网页入口直接拦截
  /// （WebView 无法按资源节流，整页不打开最可控）。
  Widget _buildThrottleCard(AppPalette palette) {
    final enabled = ref.watch(throttleModeProvider).valueOrNull ?? false;
    return SectionCard(
      title: '网络节流',
      child: SwitchListTile(
        contentPadding: EdgeInsets.zero,
        value: enabled,
        onChanged: _toggleThrottle,
        title: Text(
          '节流模式（默认关闭）',
          style: TextStyle(color: palette.text, fontSize: 14),
        ),
        subtitle: Text(
          '开启后：资讯/自选列表封面与配图不自动下载（点按单张才加载），'
          '网页文章不再在 App 内打开。行情与 K 线不受影响。',
          style: TextStyle(color: palette.muted, fontSize: 12, height: 1.5),
        ),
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
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('保存失败，请稍后重试')));
    }
  }

  Future<void> _toggleWifiOnly(bool value) async {
    try {
      await ref.read(wifiOnlyRefreshProvider.notifier).setEnabled(value);
    } on Object {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('保存失败，请稍后重试')));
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
      title: '本地全量标的索引',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '把全部 ~79072 个标的（股票/指数/基金…）缓存到本机，搜索时优先本地'
            '模糊匹配：离线可用、不受接口限流影响。构建约需 1–2 分钟，期间搜索'
            '仍走接口，完成后自动生效。',
            style: TextStyle(color: palette.muted, fontSize: 12, height: 1.6),
          ),
          const SizedBox(height: AppSpacing.sm),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: enabled,
            onChanged: building
                ? null
                : (value) => ref
                      .read(instrumentIndexProvider.notifier)
                      .setEnabled(value),
            title: const Text('闲时自动构建（7 天刷新一次）'),
            subtitle: Text(status),
          ),
          if (error != null) ...[
            Text(error, style: TextStyle(color: palette.up, fontSize: 12)),
            const SizedBox(height: AppSpacing.xs),
          ],
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: building
                  ? null
                  : () =>
                        ref.read(instrumentIndexProvider.notifier).buildIndex(),
              icon: building
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.download_for_offline_outlined, size: 18),
              label: Text(
                building
                    ? '构建中…'
                    : builtAt == null
                    ? '立即构建'
                    : '重新构建',
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 数据管理：清空自选（二次确认）、导出自选 CSV 到应用文档目录。
  Widget _buildDataManagementCard(AppPalette palette) {
    final count =
        ref.watch(watchlistControllerProvider).valueOrNull?.length ?? 0;
    final exportEmpty = count == 0 || _exporting;
    return SectionCard(
      title: '数据管理',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '清空自选会删除本机全部自选记录（不影响行情缓存）；'
            '导出 CSV 会写入应用文档目录 exports/，含 BOM，Excel 直接打开不乱码。',
            style: TextStyle(color: palette.muted, fontSize: 12, height: 1.6),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.sm,
            children: [
              Tooltip(
                message: count == 0 ? '自选为空，暂无导出的数据' : '导出自选股行情',
                child: OutlinedButton.icon(
                  onPressed: exportEmpty ? null : _exportWatchlist,
                  icon: _exporting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.file_download_outlined, size: 18),
                  label: Text(_exporting ? '导出中…' : '导出 CSV'),
                ),
              ),
              Tooltip(
                message: '把本机 SQLite 数据库（自选/行情缓存/settings）整库导出',
                child: OutlinedButton.icon(
                  onPressed: _exportingDb ? null : _exportDatabase,
                  icon: _exportingDb
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.storage_rounded, size: 18),
                  label: Text(_exportingDb ? '导出中…' : '导出数据库'),
                ),
              ),
              Tooltip(
                message: count == 0 ? '暂无自选股' : '删除全部自选',
                child: OutlinedButton.icon(
                  onPressed: _clearWatchlist,
                  icon: const Icon(Icons.playlist_remove_rounded, size: 18),
                  label: const Text('清空自选'),
                ),
              ),
            ],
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
      final base = await getApplicationDocumentsDirectory();
      final path = await ref
          .read(appDatabaseProvider)
          .exportTo('${base.path}${Platform.pathSeparator}exports');
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('数据库已导出\n$path'),
            duration: const Duration(seconds: 6),
          ),
        );
    } catch (e) {
      debugPrint('[settings] export database failed: $e');
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('导出数据库失败，请稍后重试')));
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
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text('自选列表已为空，没有需要导出的内容')));
        return;
      }
      final path = await writeWatchlistCsv(entries);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('已导出 ${entries.length} 只自选股\n$path'),
            duration: const Duration(seconds: 6),
          ),
        );
    } catch (e) {
      debugPrint('[settings] export csv failed: $e');
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('导出失败，请稍后重试')));
    } finally {
      if (mounted) {
        setState(() => _exporting = false);
      }
    }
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
    if (result.ok) {
      await _recordLastCheckAt();
    }
  }

  /// 只有校验成功才记录时间；写库失败不影响本次测试结论。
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
    final hasData = data != null && (data.quoteCount > 0 || data.barCount > 0);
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
            OutlinedButton.icon(
              onPressed: () => _clearCache(context, ref),
              icon: const Icon(Icons.delete_outline_rounded, size: 18),
              label: const Text('清除缓存'),
            ),
            TextButton(
              onPressed: hasData
                  ? () => _clearCachePart(context, ref, true)
                  : null,
              child: const Text('仅清行情'),
            ),
            TextButton(
              onPressed: hasData
                  ? () => _clearCachePart(context, ref, false)
                  : null,
              child: const Text('仅清 K 线'),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _clearCache(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(quoteRepositoryProvider).clearCache();
      ref.invalidate(cacheStatsProvider);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('缓存已清除')));
    } catch (_) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('清除失败，请重试')));
    }
  }

  /// [quotes] 为 true 时只清行情快照，否则只清 K 线。
  Future<void> _clearCachePart(
    BuildContext context,
    WidgetRef ref,
    bool quotes,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final repository = ref.read(quoteRepositoryProvider);
      if (quotes) {
        await repository.clearQuotes();
      } else {
        await repository.clearBars();
      }
      ref.invalidate(cacheStatsProvider);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(quotes ? '行情快照已清除' : 'K 线缓存已清除')),
        );
    } catch (_) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('清除失败，请重试')));
    }
  }

  /// 清空自选：二次确认 → 删库 → 让自选列表 provider 重新加载。
  ///
  /// 数量从 controller 状态里读，保证弹窗文案与用户当前看到的一致；
  /// 删库后必须 invalidate，否则其它页面仍持有旧列表的内存缓存。
  Future<void> _clearWatchlist() async {
    final count =
        ref.read(watchlistControllerProvider).valueOrNull?.length ?? 0;
    final messenger = ScaffoldMessenger.of(context);
    if (count == 0) {
      messenger.showSnackBar(const SnackBar(content: Text('自选列表已为空')));
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final palette = AppPalette.of(dialogContext);
        return AlertDialog(
          title: const Text('清空自选'),
          content: Text('将删除全部 $count 只自选股，不可撤销。'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: TextButton.styleFrom(foregroundColor: palette.up),
              child: const Text('清空'),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) {
      return;
    }

    try {
      await ref.read(watchlistRepositoryProvider).clearAll();
      ref.invalidate(watchlistControllerProvider);
      if (!mounted) {
        return;
      }
      messenger.showSnackBar(const SnackBar(content: Text('已清空自选')));
    } catch (_) {
      if (!mounted) {
        return;
      }
      messenger.showSnackBar(const SnackBar(content: Text('清空失败，请重试')));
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
