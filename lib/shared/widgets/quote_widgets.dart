import 'package:flutter/material.dart';

import '../../core/models/quote.dart';
import '../../core/utils/formatters.dart';
import '../tokens/tokens.dart';
import 'numeric.dart';

/// 涨跌幅标签（红涨绿跌，带底色胶囊）。
class ChangeBadge extends StatelessWidget {
  const ChangeBadge({
    super.key,
    required this.change,
    this.pct,
    this.compact = false,
  });

  /// 涨跌额。
  final double? change;

  /// 涨跌幅（百分比数值）。
  final double? pct;

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final color = palette.riseFall(change);
    final text = compact
        ? Fmt.percent(pct)
        : '${Fmt.change(change)}  ${Fmt.percent(pct)}';
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? AppSpacing.sm : AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: AppRadius.smAll,
      ),
      child: Text(
        text,
        style: tabular(
          (compact ? AppTextStyles.label : AppTextStyles.body).copyWith(
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

/// 行情行：左「名称 + 代码」，右「价格 + 涨跌幅」。
///
/// 自选股、搜索结果、指数卡片共用，避免三处各写一套排版。
class QuoteRow extends StatelessWidget {
  const QuoteRow({
    super.key,
    required this.name,
    required this.code,
    required this.quote,
    this.onTap,
    this.trailing,
    this.priceText,
    this.noteText,
  });

  final String name;
  final String code;
  final Quote? quote;
  final VoidCallback? onTap;
  final Widget? trailing;

  /// 覆盖价格文本（场外基金用净值，行情为空时避免显示 `--`）。
  final String? priceText;

  /// 覆盖第二行文本（如「最新净值」），默认展示涨跌幅。
  final String? noteText;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final changeColor = palette.riseFall(quote?.priceChange);
    final displayPrice = priceText ?? Fmt.price(quote?.lastPrice);
    final displayNote = noteText ?? Fmt.percent(quote?.priceChangeRatioPct);
    final priceColor = priceText == null ? changeColor : palette.text;
    final noteColor = noteText == null ? changeColor : palette.muted;
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.mdAll,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: palette.text,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    code,
                    style: AppTextStyles.caption.copyWith(color: palette.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  displayPrice,
                  style: tabular(
                    TextStyle(
                      color: priceColor,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  displayNote,
                  style: tabular(
                    AppTextStyles.caption.copyWith(color: noteColor),
                  ),
                ),
              ],
            ),
            if (trailing != null) ...[
              const SizedBox(width: AppSpacing.sm),
              trailing!,
            ],
          ],
        ),
      ),
    );
  }
}

/// 「标签 — 值」信息行（详情页 / 设置页复用）。
class InfoRow extends StatelessWidget {
  const InfoRow({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final labelStyle = AppTextStyles.label.copyWith(
      color: palette.textSecondary,
    );
    final valueStyle = tabular(
      AppTextStyles.body.copyWith(
        color: valueColor ?? palette.text,
        fontWeight: FontWeight.w500,
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // 窄屏或大字体时标签与值上下排列，避免 42% 标签列里英文折成
          // 多行后把值挤成一条细缝；常规宽度仍保持左右对齐。
          final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
          final stacked = constraints.maxWidth < 280 || textScale > 1.2;
          if (stacked) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: labelStyle),
                const SizedBox(height: AppSpacing.xs),
                Text(value, textAlign: TextAlign.start, style: valueStyle),
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 2, child: Text(label, style: labelStyle)),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                flex: 3,
                child: Text(value, textAlign: TextAlign.end, style: valueStyle),
              ),
            ],
          );
        },
      ),
    );
  }
}
