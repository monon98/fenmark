import 'package:flutter/material.dart';

import '../tokens/tokens.dart';

/// 空态插画：一块面板 + 三根柱 + 一条折线，纯绘制、无图片资源。
///
/// 用 `palette.panel/line/brand/brandSoft` 上色，随亮暗主题自动变化；
/// 对屏幕阅读器不可见（语义由 [EmptyView] 的标题承担）。
class EmptyIllustration extends StatelessWidget {
  const EmptyIllustration({super.key, this.size = 96});

  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(size),
        painter: _EmptyIllustrationPainter(palette),
      ),
    );
  }
}

class _EmptyIllustrationPainter extends CustomPainter {
  const _EmptyIllustrationPainter(this.palette);

  final AppPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final panel = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(size.width * 0.18),
    );
    canvas.drawRRect(panel, Paint()..color = palette.panel2);
    canvas.drawRRect(
      panel.deflate(size.width * 0.008),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.012
        ..color = palette.line,
    );

    final inner = size.width * 0.16;
    final chart = Rect.fromLTRB(
      inner,
      size.height * 0.30,
      size.width - inner,
      size.height - inner,
    );

    // 三根柱：高度递增，柱顶用品牌色。
    final barWidth = chart.width * 0.16;
    const heights = [0.45, 0.68, 0.9];
    for (var i = 0; i < heights.length; i++) {
      final barHeight = chart.height * heights[i];
      final left = chart.left + i * chart.width * 0.30;
      final rect = Rect.fromLTWH(
        left,
        chart.bottom - barHeight,
        barWidth,
        barHeight,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(barWidth * 0.4)),
        Paint()..color = palette.brandSoft,
      );
      final cap = Rect.fromLTWH(left, rect.top, barWidth, barWidth * 0.9);
      canvas.drawRRect(
        RRect.fromRectAndRadius(cap, Radius.circular(barWidth * 0.4)),
        Paint()..color = palette.brand,
      );
    }

    // 折线：从左下到右上，末端一个圆点。
    final points = <Offset>[
      Offset(
        chart.left + chart.width * 0.02,
        chart.bottom - chart.height * 0.25,
      ),
      Offset(
        chart.left + chart.width * 0.30,
        chart.bottom - chart.height * 0.45,
      ),
      Offset(
        chart.left + chart.width * 0.58,
        chart.bottom - chart.height * 0.38,
      ),
      Offset(chart.right, chart.bottom - chart.height * 0.95),
    ];
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.028
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = palette.brand,
    );
    canvas.drawCircle(
      points.last,
      size.width * 0.045,
      Paint()..color = palette.brand,
    );
  }

  @override
  bool shouldRepaint(_EmptyIllustrationPainter oldDelegate) =>
      oldDelegate.palette != palette;
}
