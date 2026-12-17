import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/calendar/trading_calendar_provider.dart';
import '../../../core/config/market_clock.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/tokens/tokens.dart';
import '../application/special_trade_date_provider.dart';

/// 涨跌停专题共用的交易日选择器。
///
/// 涨停统计与涨停/跌停/炸板三个股票池共享 [specialTradeDateProvider]：
/// `null` 表示跟随 [MarketClock.tradeDate]（交易日 09:00 起取当天，否则取
/// 上一交易日）；用户选中某天后，四块数据同时切换。
class TradeDatePicker extends ConsumerWidget {
  const TradeDatePicker({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final selected = ref.watch(specialTradeDateProvider);
    final auto = selected == null;
    final day = selected ?? MarketClock.tradeDate();

    return Row(
      children: [
        InkWell(
          borderRadius: AppRadius.smAll,
          onTap: () => _pick(context, ref, day),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.event_available_outlined,
                  size: 16,
                  color: palette.muted,
                ),
                const SizedBox(width: 6),
                Text(
                  L10n.current.marketTradeDateLabel,
                  style: textTheme.labelMedium?.copyWith(color: palette.muted),
                ),
                const SizedBox(width: 6),
                Text(
                  auto ? L10n.current.marketLatestTradeDate : _ymd(day),
                  style: textTheme.labelLarge,
                ),
                Icon(Icons.arrow_drop_down, size: 18, color: palette.muted),
              ],
            ),
          ),
        ),
        if (!auto) ...[
          const Spacer(),
          TextButton(
            onPressed: () =>
                ref.read(specialTradeDateProvider.notifier).state = null,
            child: Text(L10n.current.marketReset),
          ),
        ],
      ],
    );
  }

  Future<void> _pick(
    BuildContext context,
    WidgetRef ref,
    DateTime initial,
  ) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final firstDate = today.subtract(const Duration(days: 365));
    final calendar = ref.read(tradingCalendarProvider).valueOrNull;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(firstDate) || initial.isAfter(today)
          ? today
          : initial,
      firstDate: firstDate,
      lastDate: today,
      helpText: L10n.current.marketPickTradeDate,
      selectableDayPredicate: (day) =>
          calendar?.isTradingDay(day) ?? (day.weekday <= 5),
    );
    if (picked == null) {
      return;
    }
    final auto = MarketClock.tradeDate();
    final isAuto =
        picked.year == auto.year &&
        picked.month == auto.month &&
        picked.day == auto.day;
    ref.read(specialTradeDateProvider.notifier).state = isAuto
        ? null
        : DateTime(picked.year, picked.month, picked.day);
  }
}

String _ymd(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';
