import 'package:flutter/material.dart';

import '../tokens/tokens.dart';

/// 长截图的整块绘制面：自带页面底色与内边距，图片不会出现透明边或半截留白。
///
/// 作为滚动容器的直接子节点时，[RepaintBoundary] 随内容完整布局，
/// 不受视口高度限制，因此可一次渲染整页；固定区域也可直接包住使用。
class LongScreenshotSurface extends StatelessWidget {
  const LongScreenshotSurface({
    super.key,
    required this.boundaryKey,
    required this.children,
    this.padding = EdgeInsets.zero,
  });

  /// 挂到内部 [RepaintBoundary] 的全局键，供截图模块找到整块绘制面。
  final GlobalKey boundaryKey;
  final EdgeInsetsGeometry padding;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      key: boundaryKey,
      child: ColoredBox(
        color: AppPalette.of(context).bg,
        child: Padding(
          padding: padding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    );
  }
}
