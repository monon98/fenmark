import 'package:flutter/material.dart';

import '../tokens/tokens.dart';

/// 单个骨架块：圆角矩形 + 呼吸式透明度动画。
///
/// 刻意做得比 [CircularProgressIndicator] 更「像内容」：首屏加载时直接
/// 铺出真实布局的轮廓，数据到达后原地替换，避免整页 spinner 造成的跳变。
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    super.key,
    this.width,
    this.height = 14,
    this.radius = AppRadius.sm,
    this.opacity = 1,
  });

  final double? width;
  final double height;
  final double radius;

  /// 供调用方叠一层弱化（例如卡片内文字行比卡片底色更浅/更深）。
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final base = Color.alphaBlend(
      palette.text.withValues(alpha: 0.06),
      palette.panel2,
    );
    return Opacity(
      opacity: opacity,
      child: _Breath(
        child: Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: base,
            borderRadius: BorderRadius.circular(radius),
          ),
        ),
      ),
    );
  }
}

/// 指数网格的骨架：两列、与真实卡片同比例。
class SkeletonIndexGrid extends StatelessWidget {
  const SkeletonIndexGrid({super.key, this.count = 6});

  final int count;

  @override
  Widget build(BuildContext context) {
    // 与真实卡片一致：按内容自然高度排布，不依赖固定宽高比。
    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = (constraints.maxWidth - AppSpacing.md) / 2;
        return Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.md,
          children: [
            for (var i = 0; i < count; i++)
              SizedBox(
                width: cardWidth,
                child: const _SkeletonCard(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonBox(width: 76, height: 12),
                      SizedBox(height: AppSpacing.md),
                      SkeletonBox(width: 104, height: 22),
                      SizedBox(height: AppSpacing.sm),
                      SkeletonBox(width: 60, height: 12),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// 详情页骨架：头部大价格 + 盘口网格。
class SkeletonDetail extends StatelessWidget {
  const SkeletonDetail({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.page),
      children: [
        _SkeletonCard(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              SkeletonBox(width: 120, height: 16),
              SizedBox(height: AppSpacing.md),
              SkeletonBox(width: 180, height: 34),
              SizedBox(height: AppSpacing.md),
              SkeletonBox(width: 140, height: 14),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _SkeletonCard(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              SkeletonBox(width: 64, height: 12),
              SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(child: SkeletonBox(height: 14)),
                  SizedBox(width: AppSpacing.lg),
                  Expanded(child: SkeletonBox(height: 14)),
                ],
              ),
              SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(child: SkeletonBox(height: 14)),
                  SizedBox(width: AppSpacing.lg),
                  Expanded(child: SkeletonBox(height: 14)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _SkeletonCard(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: const SkeletonBox(height: 220, radius: AppRadius.md),
        ),
      ],
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard({
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: palette.panel,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: palette.line),
      ),
      child: child,
    );
  }
}

/// 呼吸动画：只在首屏骨架里跑，透明度 0.45 ↔ 0.9，0.8 秒一个来回。
class _Breath extends StatefulWidget {
  const _Breath({required this.child});

  final Widget child;

  @override
  State<_Breath> createState() => _BreathState();
}

class _BreathState extends State<_Breath> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.long,
  );

  @override
  void initState() {
    super.initState();
    _controller.repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.45, end: 0.9).animate(
        CurvedAnimation(parent: _controller, curve: AppMotion.curveStandard),
      ),
      child: widget.child,
    );
  }
}
