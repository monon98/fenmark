import 'package:flutter/material.dart';

import 'empty_illustration.dart';

import '../../core/error/app_error.dart';
import '../tokens/tokens.dart';

/// 统一小尺寸加载圈：按钮、分区、上滑加载更多等「非整页」场景共用。
///
/// 全站只保留这一个进度圈实现，尺寸/线宽/颜色口径一致；整页加载用
/// [LoadingView]，两者共用同一视觉语言。
class AppSpinner extends StatelessWidget {
  const AppSpinner({
    super.key,
    this.size = 20,
    this.strokeWidth = 2,
    this.color,
  });

  final double size;
  final double strokeWidth;

  /// 默认取品牌色；按钮内等需要跟随文字色的场景由调用方传入。
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CircularProgressIndicator(
        strokeWidth: strokeWidth,
        color: color ?? AppPalette.of(context).brand,
      ),
    );
  }
}

/// 统一加载态（居中小号进度圈 + 可选说明）。
class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.message});

  /// 可选的一句说明，例如「正在加载行情…」。
  final String? message;

  @override
  Widget build(BuildContext context) {
    final text = message;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppSpinner(size: 28, strokeWidth: 2.4),
            if (text != null) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                text,
                style: TextStyle(
                  color: AppPalette.of(context).muted,
                  fontSize: 13,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// 统一错误态：文案只取 `AppError.userMessage`，技术细节走日志。
///
/// 401（[AuthError]）额外给出「检查 API Key」入口：Key 无效时重试没有意义，
/// 直接把用户送到设置页，比让用户自己找更省事。
class ErrorView extends StatelessWidget {
  const ErrorView({
    super.key,
    required this.error,
    this.onRetry,
    this.onOpenSettings,
  });

  final AppError error;
  final VoidCallback? onRetry;

  /// 仅 [AuthError] 使用；为 null 时不展示入口。
  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final isAuth = error is AuthError;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isAuth ? Icons.key_off_rounded : Icons.cloud_off_rounded,
              size: 40,
              color: palette.muted,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              error.userMessage,
              textAlign: TextAlign.center,
              style: TextStyle(color: palette.textSecondary, fontSize: 14),
            ),
            if (isAuth && onOpenSettings != null) ...[
              const SizedBox(height: AppSpacing.lg),
              FilledButton.icon(
                onPressed: onOpenSettings,
                icon: const Icon(Icons.vpn_key_rounded, size: 18),
                label: const Text('检查 API Key'),
              ),
            ],
            if (error.retryable && onRetry != null) ...[
              const SizedBox(height: AppSpacing.lg),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('重试'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// 空态：说明「为什么空 + 下一步做什么」。
class EmptyView extends StatelessWidget {
  const EmptyView({
    super.key,
    required this.title,
    this.message,
    this.icon = Icons.inbox_rounded,
    this.action,
  });

  final String title;
  final String? message;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon == Icons.inbox_rounded)
              const EmptyIllustration()
            else
              Icon(icon, size: 40, color: palette.muted),
            const SizedBox(height: AppSpacing.md),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: palette.text,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (message != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: palette.muted,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: AppSpacing.lg),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// 离线 / 过期降级提示条（不遮挡已有缓存内容）。
class StaleNotice extends StatelessWidget {
  const StaleNotice({super.key, required this.error, this.onRetry});

  final AppError error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: palette.warning.withValues(alpha: 0.14),
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: palette.warning.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.wifi_off_rounded, size: 16, color: palette.warningText),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              error.userMessage,
              style: TextStyle(color: palette.warningText, fontSize: 12),
            ),
          ),
          if (onRetry != null)
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(
                foregroundColor: palette.warningText,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('刷新'),
            ),
        ],
      ),
    );
  }
}

/// 提示条语气：[InfoBannerTone.warning] 用于需要用户注意但不阻断的告警。
enum InfoBannerTone { neutral, warning }

/// 统一说明 / 告警提示条（不遮挡已有内容；空态 / 错误态仍用 [EmptyView] / [ErrorView]）。
///
/// 文案色取 `textSecondary` / `warningText`（AA 达标）；`warning` 只用于背景与描边。
class InfoBanner extends StatelessWidget {
  const InfoBanner({
    super.key,
    required this.message,
    this.tone = InfoBannerTone.neutral,
    this.icon,
    this.margin = EdgeInsets.zero,
  });

  final String message;
  final InfoBannerTone tone;
  final IconData? icon;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final isWarning = tone == InfoBannerTone.warning;
    final foreground = isWarning ? palette.warningText : palette.textSecondary;
    return Container(
      margin: margin,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: isWarning
            ? palette.warning.withValues(alpha: 0.14)
            : palette.panel2,
        borderRadius: AppRadius.mdAll,
        border: Border.all(
          color: isWarning
              ? palette.warning.withValues(alpha: 0.35)
              : palette.line,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon ?? Icons.info_outline_rounded,
            size: AppSpacing.lg,
            color: foreground,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: foreground, fontSize: 12, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}

/// 通用卡片容器（替代默认 Card，统一圆角 / 内边距 / 阴影）。
class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.child,
    this.title,
    this.trailing,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.margin = EdgeInsets.zero,
  });

  final Widget child;
  final String? title;
  final Widget? trailing;
  final EdgeInsets padding;
  final EdgeInsets margin;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: palette.panel,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: palette.line),
        boxShadow: AppShadow.card(palette),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title!,
                      style: TextStyle(
                        color: palette.text,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  ?trailing,
                ],
              ),
            ),
          child,
        ],
      ),
    );
  }
}

/// 区块标题右侧的「查看全部」类操作：紧凑文本按钮。
///
/// 默认 [TextButton] 的最小点击高度是 48、左右还有内边距；放进标题行或单行
/// 卡片会把行高撑到 48，看起来像标题上下多了一圈空白。这里统一压到 32 高、
/// 去掉水平内边距，让标题行回到「一行文字」的高度。
class SectionActionButton extends StatelessWidget {
  const SectionActionButton({super.key, required this.label, this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        minimumSize: const Size(0, AppSpacing.xxl),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
      ),
      child: Text(label),
    );
  }
}
