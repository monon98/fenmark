import 'package:fin_pulse/features/stock_detail/presentation/widgets/kline_chart.dart';
import 'package:flutter_test/flutter_test.dart';

/// 用户反馈：Y 轴不标最大值/最小值，但刻度线的值要展示。
void main() {
  test('只展示内部刻度，两端边界值隐藏', () {
    expect(showsAxisLabel(100, min: 100, max: 200), isFalse);
    expect(showsAxisLabel(200, min: 100, max: 200), isFalse);
    expect(showsAxisLabel(125, min: 100, max: 200), isTrue);
  });

  test('浮点误差内的边界值同样隐藏', () {
    expect(showsAxisLabel(100.0000001, min: 100, max: 200), isFalse);
    expect(showsAxisLabel(199.9999999, min: 100, max: 200), isFalse);
  });
}
