import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/app_error.dart';
import '../../../core/models/instrument.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/search_providers.dart';

/// 搜索页：代码 / 名称模糊检索（`docs/api-contract.md` §3.4）。
///
/// 输入 300ms 去抖后再发请求，避免每个字符触发一次网络调用。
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

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final query = ref.watch(searchQueryProvider);
    final results = ref.watch(searchResultsProvider(query));

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _controller,
          autofocus: true,
          textInputAction: TextInputAction.search,
          onChanged: _onChanged,
          style: TextStyle(color: palette.text, fontSize: 15),
          decoration: InputDecoration(
            border: InputBorder.none,
            hintText: '代码 / 名称，如 600519、茅台',
            hintStyle: TextStyle(color: palette.muted, fontSize: 14),
          ),
        ),
        actions: [
          if (_controller.text.isNotEmpty)
            IconButton(
              tooltip: '清空',
              onPressed: () {
                _controller.clear();
                _onChanged('');
              },
              icon: Icon(Icons.close_rounded, color: palette.muted),
            ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: query.isEmpty
          ? const EmptyView(
              title: '输入代码或名称开始搜索',
              message: '支持 A 股、指数、基金、期货等品种，例如 600519.SH、沪深300。',
              icon: Icons.search_rounded,
            )
          : results.when(
              loading: () => const LoadingView(),
              error: (error, _) => ErrorView(
                error: error is AppException
                    ? error.error
                    : const UnknownError(),
                onRetry: () => ref.invalidate(searchResultsProvider(query)),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return EmptyView(
                    title: '没有匹配「$query」的标的',
                    message: '确认代码是否带交易所后缀，或换用中文名称关键词。',
                    icon: Icons.search_off_rounded,
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => Divider(
                    color: palette.line,
                    height: 1,
                    indent: AppSpacing.page,
                    endIndent: AppSpacing.page,
                  ),
                  itemBuilder: (context, index) =>
                      _ResultTile(item: items[index]),
                );
              },
            ),
    );
  }
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({required this.item});

  final Instrument item;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.page,
        vertical: AppSpacing.xs,
      ),
      onTap: () => context.push('/stock/${item.thscode}'),
      title: Text(
        item.name,
        style: TextStyle(
          color: palette.text,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: AppSpacing.xs),
        child: Text(
          item.thscode,
          style: TextStyle(color: palette.muted, fontSize: 12),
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
          _assetLabel(item.assetType),
          style: TextStyle(color: palette.textSecondary, fontSize: 11),
        ),
      ),
    );
  }

  String _assetLabel(AssetType type) => switch (type) {
    AssetType.stock => 'A股',
    AssetType.index => '指数',
    AssetType.fund => '基金',
    AssetType.futures => '期货',
    AssetType.option => '期权',
    AssetType.bond => '债券',
    AssetType.unknown => '其他',
  };
}
