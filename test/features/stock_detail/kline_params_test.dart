import 'package:fin_pulse/core/models/kline.dart';
import 'package:fin_pulse/features/stock_detail/application/stock_detail_provider.dart';
import 'package:flutter_test/flutter_test.dart';

/// 用户反馈：指数不支持周/月查询，也不该出现复权选项。
void main() {
  test('指数强制日 K · 不复权', () {
    final params = effectiveKlineParams(
      isIndex: true,
      interval: KlineInterval.week,
      adjust: AdjustType.forward,
    );
    expect(params.interval, KlineInterval.day);
    expect(params.adjust, AdjustType.none);
  });

  test('个股保留用户选择的周期与复权', () {
    final params = effectiveKlineParams(
      isIndex: false,
      interval: KlineInterval.month,
      adjust: AdjustType.backward,
    );
    expect(params.interval, KlineInterval.month);
    expect(params.adjust, AdjustType.backward);
  });
}
