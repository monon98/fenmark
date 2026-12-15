import 'package:flutter/widgets.dart';

import '../tokens/tokens.dart';

/// 宽屏下把内容限制在 [AppLayout.maxContentWidth] 内并水平居中；
/// 窄屏（宽度不足上限）直接占满。子组件仍拿到完整高度约束，
/// 因此内部可直接放 `ListView` / `Column + Expanded`。
class MaxContentWidth extends StatelessWidget {
  const MaxContentWidth({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppLayout.maxContentWidth),
        child: SizedBox.expand(child: child),
      ),
    );
  }
}
