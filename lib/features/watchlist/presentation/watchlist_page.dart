import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_shell.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/state_views.dart';

/// 自选页（骨架）。真实实现见 `docs/development-plan.md` 工作流 B。
class WatchlistPage extends ConsumerWidget {
  const WatchlistPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: const TabAppBar(title: '自选'),
      body: EmptyView(
        title: '还没有自选股',
        message:
            '搜索标的后点击「加入自选」即可在这里跟踪行情。\n'
            '（列表、分组、拖动排序由工作流 B 实现，数据表已就绪。）',
        icon: Icons.star_border_rounded,
        action: FilledButton.tonal(
          onPressed: () => context.push('/search'),
          child: const Text('去搜索标的'),
        ),
      ),
    );
  }
}

/// 自选页占位说明卡（工作流 B 落地后可删除）。
class WatchlistPlaceholderCard extends StatelessWidget {
  const WatchlistPlaceholderCard({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return SectionCard(
      title: '并行开发占位',
      child: Text(
        '负责范围：watchlist / watchlist_items 读写、批量行情刷新、拖动排序、空态与错误态。\n'
        '交付后请删除本卡片与 WatchlistPage 中的占位文案。',
        style: TextStyle(color: palette.muted, fontSize: 12, height: 1.6),
      ),
    );
  }
}
