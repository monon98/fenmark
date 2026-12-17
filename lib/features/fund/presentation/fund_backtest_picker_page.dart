import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/data/watchlist_repository.dart';
import '../../../core/models/instrument.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/app_search_field.dart';
import '../../../shared/widgets/state_views.dart';
import '../../search/application/search_providers.dart';
import '../../watchlist/application/watchlist_providers.dart';
import '../../../shared/widgets/max_content_width.dart';

/// 工具里的「基金回测」入口：先选一只基金，再进入在线回测。
///
/// 支持搜索（本地索引优先）与从全部自选分组挑选；选中后直接 push
/// `/fund/:thscode/backtest`，与详情页原先的「在线回测」入口等价。
class FundBacktestPickerPage extends ConsumerStatefulWidget {
  const FundBacktestPickerPage({super.key});

  @override
  ConsumerState<FundBacktestPickerPage> createState() =>
      _FundBacktestPickerPageState();
}

class _FundBacktestPickerPageState
    extends ConsumerState<FundBacktestPickerPage> {
  String _keyword = '';
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _onKeywordChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) {
        return;
      }
      setState(() => _keyword = value.trim());
    });
  }

  void _open(String thscode) => context.push('/fund/$thscode/backtest');

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final l10n = L10n.current;
    final entries =
        ref.watch(watchlistAllEntriesProvider).valueOrNull ??
        const <WatchlistEntry>[];
    final watchlistFunds = [
      for (final entry in entries)
        if (entry.category == AssetType.fund) entry,
    ];
    final results = _keyword.isEmpty
        ? const <Instrument>[]
        : ref
                  .watch(
                    searchResultsProvider((
                      keyword: _keyword,
                      exchange: null,
                      assetType: null,
                    )),
                  )
                  .valueOrNull ??
              const <Instrument>[];
    final funds = [
      for (final item in results)
        if (item.assetType == AssetType.fund) item,
    ];
    return Scaffold(
      appBar: AppBar(title: Text(l10n.fundBacktestTitle)),
      body: MaxContentWidth(
        child: ListView(
          padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.sm,
                AppSpacing.page,
                AppSpacing.sm,
              ),
              child: Text(
                l10n.fundBacktestPickerDescription,
                style: TextStyle(
                  color: palette.muted,
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
              child: AppSearchField(
                hintText: l10n.fundBacktestPickerSearchHint,
                onChanged: _onKeywordChanged,
              ),
            ),
            if (_keyword.isNotEmpty) ...[
              _SectionLabel(text: l10n.fundBacktestPickerSearchResults),
              if (funds.isEmpty)
                InfoBanner(
                  message: l10n.fundBacktestPickerNoMatch,
                  margin: EdgeInsets.symmetric(
                    horizontal: AppSpacing.page,
                    vertical: AppSpacing.sm,
                  ),
                ),
              for (final item in funds)
                ListTile(
                  dense: true,
                  title: Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(item.thscode),
                  trailing: const Icon(Icons.chevron_right_rounded, size: 18),
                  onTap: () => _open(item.thscode),
                ),
            ],
            _SectionLabel(text: l10n.fundBacktestPickerWatchlist),
            if (watchlistFunds.isEmpty)
              InfoBanner(
                message: l10n.fundBacktestPickerWatchlistEmpty,
                margin: EdgeInsets.symmetric(
                  horizontal: AppSpacing.page,
                  vertical: AppSpacing.sm,
                ),
              ),
            for (final entry in watchlistFunds)
              ListTile(
                dense: true,
                title: Text(
                  entry.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text('${entry.thscode} · ${entry.category.label}'),
                trailing: const Icon(Icons.chevron_right_rounded, size: 18),
                onTap: () => _open(entry.thscode),
              ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.md,
        AppSpacing.page,
        AppSpacing.xs,
      ),
      child: Text(
        text,
        style: TextStyle(
          color: palette.muted,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
