import 'package:flutter/material.dart';

import '../tokens/tokens.dart';

/// 顶部轻提示：用于「加入 / 移出自选」这类一次性反馈。
///
/// 与 SnackBar 相比：从顶部滑入、停留约 1.4s 后自动淡出，不遮挡底部操作区，
/// 也不会在页面连续操作时堆积成一条「消息队列」。
///
/// 全站统一的轻反馈入口是 [showAppNotice]：成功/失败使用同一布局，失败时
/// 自动换警告图标与配色；需要撤销等操作的场景才用 SnackBar。
void showTopToast(
  BuildContext context,
  String message, {
  IconData icon = Icons.check_circle_rounded,
  bool success = true,
  Duration duration = const Duration(milliseconds: 1600),
}) {
  final overlay = Overlay.of(context, rootOverlay: true);
  final palette = AppPalette.of(context);
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (context) => _TopToast(
      entry: entry,
      message: message,
      icon: icon,
      color: success ? palette.brand : palette.warningText,
      duration: duration,
    ),
  );
  overlay.insert(entry);
}

/// 统一轻提示：成功走品牌色勾，失败走警告色；文案过长自动两行省略。
void showAppNotice(
  BuildContext context,
  String message, {
  bool success = true,
  Duration? duration,
}) {
  showTopToast(
    context,
    message,
    success: success,
    icon: success ? Icons.check_circle_rounded : Icons.warning_amber_rounded,
    duration:
        duration ?? Duration(milliseconds: message.length > 18 ? 2400 : 1600),
  );
}

class _TopToast extends StatefulWidget {
  const _TopToast({
    required this.entry,
    required this.message,
    required this.icon,
    required this.color,
    required this.duration,
  });

  final OverlayEntry entry;
  final String message;
  final IconData icon;
  final Color color;
  final Duration duration;

  @override
  State<_TopToast> createState() => _TopToastState();
}

class _TopToastState extends State<_TopToast>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );

  @override
  void initState() {
    super.initState();
    _controller.forward().whenComplete(() {
      if (mounted) {
        widget.entry.remove();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final t = _controller.value;
            // 0→0.12 淡入，0.85→1 淡出，中间保持完全可见。
            final opacity = t < 0.12
                ? t / 0.12
                : t > 0.85
                ? (1 - t) / 0.15
                : 1.0;
            return Opacity(
              opacity: opacity.clamp(0.0, 1.0),
              child: Transform.translate(
                offset: Offset(0, (1 - opacity.clamp(0.0, 1.0)) * -12),
                child: child,
              ),
            );
          },
          child: Center(
            child: Material(
              color: Colors.transparent,
              child: Container(
                constraints: const BoxConstraints(maxWidth: 320),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: palette.panel2,
                  borderRadius: AppRadius.pillAll,
                  border: Border.all(color: palette.line),
                  boxShadow: AppShadow.card(palette),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(widget.icon, size: 16, color: widget.color),
                    const SizedBox(width: AppSpacing.sm),
                    Flexible(
                      child: Text(
                        widget.message,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: palette.text,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
