import 'package:flutter/material.dart';

import '../../../../core/models/quote.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/tokens/tokens.dart';

/// 日 K 下方的「周线概览」条：把日线按自然周聚合，点选某一周后主图聚焦该周。
///
/// 与主图联动：点击/拖动概览条回调该周的日线起止下标（含端点），
/// 主图据此把可见视窗移到该周。仅在日 K 周期展示。
class KlineWeeklyOverview extends StatelessWidget {
  const KlineWeeklyOverview({
    super.key,
    required this.dailyBars,
    this.height = 36,
    this.maxWeeks = 30,
    this.selectedWeekStart,
    this.onSelect,
  });

  final List<Quote> dailyBars;
  final double height;

  /// 最多展示最近 N 周，避免窄屏挤成一团。
  final int maxWeeks;

  /// 当前聚焦周的起始日线下标（用于高亮）；null 表示未选中。
  final int? selectedWeekStart;

  /// 回调：该周的日线起止下标（含端点）。
  final void Function(int firstIndex, int lastIndex)? onSelect;

  /// 按「周一为起点」把日线切成周，返回每根周线的日线下标区间。
  static List<({int start, int end})> weeksOf(List<Quote> bars) {
    final weeks = <({int start, int end})>[];
    var start = -1;
    var weekKey = -1;
    for (var i = 0; i < bars.length; i++) {
      final ms = bars[i].timestamp;
      if (ms == null) {
        continue;
      }
      final date = DateTime.fromMillisecondsSinceEpoch(ms);
      // ISO 周：以周一 00:00 为键。
      final monday = DateTime(
        date.year,
        date.month,
        date.day,
      ).subtract(Duration(days: date.weekday - 1));
      final key = monday.millisecondsSinceEpoch;
      if (key != weekKey) {
        if (start >= 0) {
          weeks.add((start: start, end: i - 1));
        }
        weekKey = key;
        start = i;
      }
    }
    if (start >= 0) {
      weeks.add((start: start, end: bars.length - 1));
    }
    return weeks;
  }

  @override
  Widget build(BuildContext context) {
    final weeks = weeksOf(dailyBars);
    if (weeks.length < 2) {
      return const SizedBox.shrink();
    }
    final palette = AppPalette.of(context);
    final shown = weeks.length > maxWeeks
        ? weeks.sublist(weeks.length - maxWeeks)
        : weeks;
    final offset = weeks.length - shown.length;
    return LayoutBuilder(
      builder: (context, constraints) {
        final slot = constraints.maxWidth / shown.length;
        return Semantics(
          container: true,
          label: L10n.current.stockWeeklyOverviewSemantics(shown.length),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (details) {
              final index = (details.localPosition.dx / slot).floor().clamp(
                0,
                shown.length - 1,
              );
              final week = shown[index];
              onSelect?.call(week.start, week.end);
            },
            onHorizontalDragUpdate: (details) {
              final index = (details.localPosition.dx / slot).floor().clamp(
                0,
                shown.length - 1,
              );
              final week = shown[index];
              onSelect?.call(week.start, week.end);
            },
            child: Container(
              height: height,
              decoration: BoxDecoration(
                color: palette.panel,
                borderRadius: AppRadius.smAll,
                border: Border.all(color: palette.line),
              ),
              padding: EdgeInsets.symmetric(horizontal: slot * 0.18),
              child: CustomPaint(
                painter: _WeeklyOverviewPainter(
                  bars: dailyBars,
                  weeks: shown,
                  offset: offset,
                  slot: slot,
                  up: palette.up,
                  down: palette.down,
                  muted: palette.muted,
                  selected: selectedWeekStart,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _WeeklyOverviewPainter extends CustomPainter {
  _WeeklyOverviewPainter({
    required this.bars,
    required this.weeks,
    required this.offset,
    required this.slot,
    required this.up,
    required this.down,
    required this.muted,
    required this.selected,
  });

  final List<Quote> bars;
  final List<({int start, int end})> weeks;
  final int offset;
  final double slot;
  final Color up;
  final Color down;
  final Color muted;
  final int? selected;

  @override
  void paint(Canvas canvas, Size size) {
    if (weeks.isEmpty || size.width <= 0) {
      return;
    }
    final highs = <double>[];
    final lows = <double>[];
    for (final week in weeks) {
      for (var i = week.start; i <= week.end; i++) {
        final bar = bars[i];
        final high = bar.highPrice ?? bar.lastPrice;
        final low = bar.lowPrice ?? bar.lastPrice;
        if (high != null) {
          highs.add(high);
        }
        if (low != null) {
          lows.add(low);
        }
      }
    }
    if (highs.isEmpty || lows.isEmpty) {
      return;
    }
    final max = highs.reduce((a, b) => a > b ? a : b);
    final min = lows.reduce((a, b) => a < b ? a : b);
    if (max - min < 1e-9) {
      return;
    }
    double y(double value) =>
        size.height - (value - min) / (max - min) * size.height;
    for (var i = 0; i < weeks.length; i++) {
      final week = weeks[i];
      final open = bars[week.start].openPrice ?? bars[week.start].lastPrice;
      final close = bars[week.end].lastPrice ?? open;
      if (open == null || close == null) {
        continue;
      }
      var high = open;
      var low = open;
      for (var j = week.start; j <= week.end; j++) {
        final h = bars[j].highPrice;
        final l = bars[j].lowPrice;
        if (h != null && h > high) {
          high = h;
        }
        if (l != null && l < low) {
          low = l;
        }
      }
      final color = close >= open ? up : down;
      final cx = slot * i + slot / 2;
      final isSelected = selected != null && week.start == selected;
      final paint = Paint()
        ..color = isSelected ? color : color.withValues(alpha: 0.75)
        ..strokeWidth = isSelected ? 3 : 1.4;
      // 影线
      canvas.drawLine(Offset(cx, y(high)), Offset(cx, y(low)), paint);
      // 实体
      final bodyTop = y(open > close ? open : close);
      final bodyBottom = y(open > close ? close : open);
      final rect = Rect.fromLTRB(
        cx - slot * 0.28,
        bodyTop,
        cx + slot * 0.28,
        bodyBottom < bodyTop + 1 ? bodyTop + 1 : bodyBottom,
      );
      canvas.drawRect(
        rect,
        Paint()..color = isSelected ? color : color.withValues(alpha: 0.6),
      );
    }
    // 选中周指示线
    if (selected != null) {
      final index = weeks.indexWhere((w) => w.start == selected);
      if (index >= 0) {
        final cx = slot * index + slot / 2;
        canvas.drawLine(
          Offset(cx, 0),
          Offset(cx, size.height),
          Paint()
            ..color = muted.withValues(alpha: 0.5)
            ..strokeWidth = 1,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WeeklyOverviewPainter oldDelegate) =>
      oldDelegate.selected != selected ||
      oldDelegate.bars != bars ||
      oldDelegate.weeks != weeks;
}
