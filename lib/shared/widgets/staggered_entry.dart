import 'package:flutter/material.dart';

import '../tokens/tokens.dart';

/// 列表项进入动效：淡入 + 轻微上移，按 [index] 以 [AppMotion.stagger] 错峰。
///
/// 只在首次挂载时播放；`index` 超过 [cap] 后与 [cap] 同样延迟，避免长列表
/// 末尾等待过久。系统关闭动画（`MediaQuery.disableAnimationsOf`）时直接呈现。
class StaggeredEntry extends StatefulWidget {
  const StaggeredEntry({
    super.key,
    required this.index,
    required this.child,
    this.cap = 8,
  });

  final int index;
  final Widget child;

  /// 错峰累计上限（第 cap 项之后不再增加延迟）。
  final int cap;

  @override
  State<StaggeredEntry> createState() => _StaggeredEntryState();
}

class _StaggeredEntryState extends State<StaggeredEntry>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _offset;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    final delay = AppMotion.stagger * widget.index.clamp(0, widget.cap);
    final total = AppMotion.standard + delay;
    _controller = AnimationController(vsync: this, duration: total);
    final begin = delay.inMicroseconds / total.inMicroseconds;
    final curve = CurvedAnimation(
      parent: _controller,
      curve: Interval(begin, 1, curve: AppMotion.curveEnter),
    );
    _opacity = curve;
    _offset = Tween<Offset>(
      begin: const Offset(0, 0.04),
      end: Offset.zero,
    ).animate(curve);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(position: _offset, child: widget.child),
    );
  }
}
