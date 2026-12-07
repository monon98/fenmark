import 'package:fin_pulse/app/theme/app_theme.dart';
import 'package:fin_pulse/core/models/special_market.dart';
import 'package:fin_pulse/features/market/application/special_data_providers.dart';
import 'package:fin_pulse/features/watchlist/presentation/widgets/watchlist_anomaly_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child, List<Override> overrides) {
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  const item = AnomalyItem(
    stockName: '贵州茅台',
    analysisContent: '白酒板块走强带动股价异动。',
    keywordList: ['白酒', '消费'],
    thscode: '600519.SH',
    tagName: '大涨',
  );

  testWidgets('自选异动解读：展示当日异动股票与原因', (tester) async {
    await tester.pumpWidget(
      _wrap(const WatchlistAnomalyCard(codes: ['600519.SH']), [
        anomalyAnalysisStockProvider.overrideWith(
          (ref, codes) async => const [item],
        ),
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.text('异动解读'), findsOneWidget);
    expect(find.text('1 只'), findsOneWidget);
    expect(find.text('大涨'), findsOneWidget);
    expect(find.text('贵州茅台'), findsOneWidget);
    expect(find.text('白酒板块走强带动股价异动。'), findsOneWidget);
  });

  testWidgets('自选异动解读：点击就地展开全文与详情入口', (tester) async {
    await tester.pumpWidget(
      _wrap(const WatchlistAnomalyCard(codes: ['600519.SH']), [
        anomalyAnalysisStockProvider.overrideWith(
          (ref, codes) async => const [item],
        ),
      ]),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('贵州茅台'));
    await tester.pumpAndSettle();

    expect(find.text('600519.SH'), findsOneWidget);
    expect(find.text('白酒板块走强带动股价异动。'), findsWidgets);
    expect(find.text('#白酒'), findsOneWidget);
    expect(find.text('进入个股详情'), findsOneWidget);
  });

  testWidgets('自选异动解读：当日无异动时隐藏', (tester) async {
    await tester.pumpWidget(
      _wrap(const WatchlistAnomalyCard(codes: ['600519.SH']), [
        anomalyAnalysisStockProvider.overrideWith(
          (ref, codes) async => const [],
        ),
      ]),
    );
    await tester.pumpAndSettle();
    expect(find.text('异动解读'), findsNothing);
  });

  testWidgets('自选异动解读：没有 A 股代码时不发请求', (tester) async {
    await tester.pumpWidget(
      _wrap(const WatchlistAnomalyCard(codes: []), [
        anomalyAnalysisStockProvider.overrideWith((ref, codes) async {
          fail('不应发起批量异动查询');
        }),
      ]),
    );
    await tester.pumpAndSettle();
    expect(find.text('异动解读'), findsNothing);
  });
}
