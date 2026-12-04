import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/app_error.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/index_constituents_provider.dart';

/// 指数成分股：可搜索过滤，点一行进入个股详情。
class IndexConstituentsPage extends ConsumerStatefulWidget {
  const IndexConstituentsPage({super.key, required this.thscode});

  final String thscode;

  @override
  ConsumerState<IndexConstituentsPage> createState() =>
      _IndexConstituentsPageState();
}

class _IndexConstituentsPageState extends ConsumerState<IndexConstituentsPage> {
  final _controller = TextEditingController();
  String _keyword = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final async = ref.watch(indexConstituentsProvider(widget.thscode));
    return Scaffold(
      appBar: AppBar(title: Text('${widget.thscode} 成分股')),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ErrorView(
          error: error is AppError ? error : const NetworkError(),
          onRetry: () =>
              ref.invalidate(indexConstituentsProvider(widget.thscode)),
        ),
        data: (items) {
          final keyword = _keyword.trim();
          final filtered = keyword.isEmpty
              ? items
              : items
                    .where(
                      (item) =>
                          item.name.contains(keyword) ||
                          item.thscode.contains(keyword.toUpperCase()) ||
                          (item.ticker ?? '').contains(keyword),
                    )
                    .toList();
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.md,
                  AppSpacing.page,
                  AppSpacing.sm,
                ),
                child: TextField(
                  controller: _controller,
                  onChanged: (value) => setState(() => _keyword = value),
                  decoration: InputDecoration(
                    hintText: '搜索名称或代码（共 ${items.length} 只）',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    isDense: true,
                    border: OutlineInputBorder(borderRadius: AppRadius.mdAll),
                  ),
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? const EmptyView(
                        title: '没有匹配的成分股',
                        icon: Icons.search_off_rounded,
                      )
                    : ListView.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) =>
                            Divider(color: palette.line, height: 1),
                        itemBuilder: (context, index) {
                          final item = filtered[index];
                          return ListTile(
                            dense: true,
                            title: Text(
                              item.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              item.thscode,
                              style: TextStyle(color: palette.muted),
                            ),
                            trailing: Icon(
                              Icons.chevron_right_rounded,
                              color: palette.muted,
                            ),
                            onTap: () => context.push('/stock/${item.thscode}'),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
