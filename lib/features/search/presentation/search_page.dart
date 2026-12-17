import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/app_error.dart';
import '../../../core/models/instrument.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/app_filter_chip.dart';
import '../../../shared/widgets/app_search_field.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/staggered_entry.dart';
import '../application/hot_search_instruments.dart';
import '../application/search_providers.dart';
import '../../../shared/widgets/max_content_width.dart';

/// 搜索页：代码 / 名称模糊检索（`docs/api-contract.md` §3.4）。
///
/// - 输入 300ms 去抖后再发请求，避免每个字符触发一次网络调用；
/// - 关键词为空时展示「最近搜索」（本地 `app_settings`，最多 20 条、展示 8 条）；
/// - 结果始终展示细分类型标签；仅已支持详情页的类型（A 股 / 指数 / 基金）可点击进入，
///   同时把标的名称写入最近搜索，其余类型（期货 / 期权 / 外汇等）置灰不可点击。
class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  static const Duration _debounce = Duration(milliseconds: 300);

  final TextEditingController _controller = TextEditingController();
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _timer?.cancel();
    _timer = Timer(_debounce, () {
      if (!mounted) {
        return;
      }
      ref.read(searchQueryProvider.notifier).state = value.trim();
    });
  }

  /// 点击「最近搜索」：立即填充并搜索（不再走 300ms 去抖）。
  void _applyKeyword(String keyword) {
    final text = keyword.trim();
    if (text.isEmpty) {
      return;
    }
    _timer?.cancel();
    _controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    ref.read(searchQueryProvider.notifier).state = text;
    unawaited(ref.read(recentSearchesProvider.notifier).record(text));
  }

  void _openDetail(Instrument item) {
    if (!item.hasDetailPage) {
      return;
    }
    final keyword = item.name.trim().isEmpty ? item.thscode : item.name;
    unawaited(ref.read(recentSearchesProvider.notifier).record(keyword));
    if (item.assetType == AssetType.fund) {
      context.push('/fund/${item.thscode}', extra: item.name);
      return;
    }
    context.push('/stock/${item.thscode}');
  }

  void _clearFilters() {
    ref.read(searchExchangeProvider.notifier).state = null;
    ref.read(searchAssetTypeProvider.notifier).state = null;
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final query = ref.watch(searchQueryProvider);
    final exchange = ref.watch(searchExchangeProvider);
    final assetType = ref.watch(searchAssetTypeProvider);
    final searchQuery = (
      keyword: query,
      exchange: exchange,
      assetType: assetType,
    );
    final results = ref.watch(searchResultsProvider(searchQuery));

    return Scaffold(
      appBar: AppBar(titleSpacing: 0, title: const Text('搜索')),
      body: MaxContentWidth(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.sm,
                AppSpacing.page,
                AppSpacing.sm,
              ),
              child: AppSearchField(
                controller: _controller,
                autofocus: true,
                hintText: '代码 / 名称，如 600519、茅台',
                onChanged: _onChanged,
              ),
            ),
            _SearchFilterBar(
              palette: palette,
              exchange: exchange,
              assetType: assetType,
              onExchangeChanged: (value) =>
                  ref.read(searchExchangeProvider.notifier).state = value,
              onAssetTypeChanged: (value) =>
                  ref.read(searchAssetTypeProvider.notifier).state = value,
            ),
            Expanded(
              child: query.isEmpty
                  ? _RecentSearchesView(onPick: _applyKeyword)
                  : results.when(
                      loading: () => const LoadingView(message: '正在搜索…'),
                      error: (error, _) => ErrorView(
                        error: error is AppException
                            ? error.error
                            : const UnknownError(),
                        onRetry: () =>
                            ref.invalidate(searchResultsProvider(searchQuery)),
                        onOpenSettings: () => context.push('/settings/token'),
                      ),
                      data: (items) {
                        if (items.isEmpty) {
                          final hasFilters =
                              exchange != null || assetType != null;
                          return ListView(
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.xxl,
                            ),
                            children: [
                              EmptyView(
                                title: '没有匹配「$query」的 thscode',
                                message: hasFilters
                                    ? '当前交易所 / 类型筛选下无结果，可清空筛选或换个关键词。'
                                    : '换个关键词试试，或确认代码是否带交易所后缀（如 600519.SH）。',
                                icon: Icons.search_off_rounded,
                                action: hasFilters
                                    ? TextButton(
                                        onPressed: _clearFilters,
                                        child: const Text('清空筛选'),
                                      )
                                    : null,
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.page,
                                ),
                                child: _HotSearchSection(
                                  title: '试试这些热门 thscode',
                                  onPick: _applyKeyword,
                                ),
                              ),
                            ],
                          );
                        }
                        return ListView.separated(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.sm,
                          ),
                          itemCount: items.length,
                          separatorBuilder: (_, index) => Divider(
                            color: palette.line,
                            height: 1,
                            indent: AppSpacing.page,
                            endIndent: AppSpacing.page,
                          ),
                          itemBuilder: (context, index) {
                            final item = items[index];
                            return StaggeredEntry(
                              index: index,
                              child: _ResultTile(
                                item: item,
                                onTap: item.hasDetailPage
                                    ? () => _openDetail(item)
                                    : null,
                              ),
                            );
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 关键词为空时的「最近搜索 + 热门标的」区块。
class _RecentSearchesView extends ConsumerWidget {
  const _RecentSearchesView({required this.onPick});

  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final recent = ref.watch(recentSearchesProvider);
    final items = (recent.valueOrNull ?? const <String>[])
        .take(kRecentSearchDisplayLimit)
        .toList(growable: false);

    if (recent.isLoading) {
      return const LoadingView(message: '正在搜索…');
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.lg,
        AppSpacing.page,
        AppSpacing.xxl,
      ),
      children: [
        if (items.isEmpty)
          const EmptyView(
            title: '输入代码或名称开始搜索',
            message: '支持 A 股、指数、基金、期货等品种，例如 600519.SH、沪深300。',
            icon: Icons.search_rounded,
          )
        else ...[
          Row(
            children: [
              Text(
                '最近搜索',
                style: TextStyle(
                  color: palette.text,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () => unawaited(
                  ref.read(recentSearchesProvider.notifier).clear(),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: palette.muted,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                  ),
                  minimumSize: const Size(0, 32),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('清空'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final keyword in items)
                _RecentChip(keyword: keyword, onTap: () => onPick(keyword)),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
        _HotSearchSection(onPick: onPick),
      ],
    );
  }
}

/// 热门标的区块：标题 + 胶囊，点击后直接以代码检索。
class _HotSearchSection extends StatelessWidget {
  const _HotSearchSection({required this.onPick, this.title = '热门 thscode'});

  final ValueChanged<String> onPick;
  final String title;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: palette.text,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final hot in kHotSearchInstruments)
              _HotChip(hot: hot, onTap: () => onPick(hot.code)),
          ],
        ),
      ],
    );
  }
}

class _HotChip extends StatelessWidget {
  const _HotChip({required this.hot, required this.onTap});

  final HotSearchInstrument hot;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Material(
      color: palette.panel,
      borderRadius: AppRadius.pillAll,
      child: InkWell(
        borderRadius: AppRadius.pillAll,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            borderRadius: AppRadius.pillAll,
            border: Border.all(color: palette.line),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                hot.name,
                style: TextStyle(color: palette.textSecondary, fontSize: 13),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                hot.typeLabel,
                style: TextStyle(color: palette.muted, fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentChip extends StatelessWidget {
  const _RecentChip({required this.keyword, required this.onTap});

  final String keyword;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Material(
      color: palette.panel,
      borderRadius: AppRadius.pillAll,
      child: InkWell(
        borderRadius: AppRadius.pillAll,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            borderRadius: AppRadius.pillAll,
            border: Border.all(color: palette.line),
          ),
          child: Text(
            keyword,
            style: TextStyle(color: palette.textSecondary, fontSize: 13),
          ),
        ),
      ),
    );
  }
}

/// 搜索过滤条：交易所 + 标的类型，两排横向滚动 chip。
class _SearchFilterBar extends StatelessWidget {
  const _SearchFilterBar({
    required this.palette,
    required this.exchange,
    required this.assetType,
    required this.onExchangeChanged,
    required this.onAssetTypeChanged,
  });

  static const List<(String, String)> _exchanges = [
    ('SH', '上交所'),
    ('SZ', '深交所'),
    ('BJ', '北交所'),
  ];

  static const List<(String, String)> _assetTypes = [
    ('a-share', 'A 股'),
    ('a-share-index', '指数'),
    ('fund-etf', 'ETF'),
    ('fund-lof', 'LOF'),
    ('fund-otc', '场外基金'),
    ('fund-reits', 'REITs'),
    ('futures', '期货'),
    ('futures-commodity-index', '商品指数'),
    ('options', '期权'),
    ('forex', '外汇'),
  ];

  final AppPalette palette;
  final String? exchange;
  final String? assetType;
  final ValueChanged<String?> onExchangeChanged;
  final ValueChanged<String?> onAssetTypeChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        children: [
          _row(
            '交易所',
            _exchanges,
            selected: exchange,
            onChanged: onExchangeChanged,
          ),
          const SizedBox(height: AppSpacing.xs),
          _row(
            '类型',
            _assetTypes,
            selected: assetType,
            onChanged: onAssetTypeChanged,
          ),
        ],
      ),
    );
  }

  Widget _row(
    String name,
    List<(String, String)> options, {
    required String? selected,
    required ValueChanged<String?> onChanged,
  }) {
    return SizedBox(
      height: 26,
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsets.only(left: AppSpacing.page),
            child: Text(
              name,
              style: TextStyle(color: palette.muted, fontSize: 11),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(right: AppSpacing.page),
              children: [
                AppFilterChip(
                  label: '全部',
                  selected: selected == null,
                  fontSize: 11,
                  onTap: () => onChanged(null),
                ),
                for (final (value, label) in options) ...[
                  const SizedBox(width: AppSpacing.xs),
                  AppFilterChip(
                    label: label,
                    selected: selected == value,
                    fontSize: 11,
                    onTap: () => onChanged(selected == value ? null : value),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({required this.item, required this.onTap});

  final Instrument item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final enabled = item.hasDetailPage;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.page,
        vertical: AppSpacing.xs,
      ),
      onTap: onTap,
      title: Text(
        item.name.isEmpty ? item.thscode : item.name,
        style: TextStyle(
          color: enabled ? palette.text : palette.muted,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: AppSpacing.xs),
        child: Text(
          [
            if (item.displayCode.isNotEmpty) item.displayCode,
            if ((item.exchange ?? '').isNotEmpty) Fmt.exchange(item.exchange),
            if (!enabled) '暂无详情页',
          ].join(' · '),
          style: TextStyle(
            color: enabled
                ? palette.muted
                : palette.muted.withValues(alpha: 0.8),
            fontSize: 12,
          ),
        ),
      ),
      trailing: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: palette.panel2,
          borderRadius: AppRadius.smAll,
        ),
        child: Text(
          item.typeLabel,
          style: TextStyle(
            color: enabled ? palette.textSecondary : palette.muted,
            fontSize: 11,
          ),
        ),
      ),
    );
  }
}
