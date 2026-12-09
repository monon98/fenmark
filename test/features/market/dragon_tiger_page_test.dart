import 'package:fin_pulse/app/theme/app_theme.dart';
import 'package:fin_pulse/core/models/special_market.dart';
import 'package:fin_pulse/features/market/application/special_data_providers.dart';
import 'package:fin_pulse/features/market/presentation/special_data_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('龙虎榜：游资榜按游资聚合并展示关联个股', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dragonTigerListProvider.overrideWith((ref, boardType) async {
            if (boardType == 'hot_money') {
              return const DragonTigerList(
                tradeDate: '2026-12-05',
                boardType: 'hot_money',
                hotMoneyItems: [
                  HotMoneyItem(
                    name: '章盟主',
                    buying: 12300000,
                    rows: [
                      DragonTigerStock(
                        thscode: '600519.SH',
                        name: '贵州茅台',
                        netValue: 8000000,
                        change: 0.1,
                      ),
                    ],
                  ),
                ],
              );
            }
            return const DragonTigerList(tradeDate: '2026-12-05');
          }),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const DragonTigerPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('游资榜'));
    await tester.pumpAndSettle();

    expect(find.text('章盟主'), findsOneWidget);
    expect(find.text('1 只关联个股'), findsOneWidget);
  });

  testWidgets('龙虎榜：游资榜个股弹层含机构与游资明细', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dragonTigerListProvider.overrideWith((ref, boardType) async {
            if (boardType == 'hot_money') {
              return const DragonTigerList(
                tradeDate: '2026-12-05',
                boardType: 'hot_money',
                hotMoneyItems: [
                  HotMoneyItem(
                    name: '章盟主',
                    buying: 12300000,
                    rows: [
                      DragonTigerStock(
                        thscode: '600519.SH',
                        name: '贵州茅台',
                        change: 0.1,
                        netValue: 8000000,
                        orgNetValue: 5000000,
                        orgNetRate: 0.02,
                        orgBuyNum: 2,
                        orgSellNum: 1,
                        hotMoneyItemNetValue: 3000000,
                        hotMoneyItemNetRate: 0.0375,
                      ),
                    ],
                  ),
                ],
              );
            }
            return const DragonTigerList(tradeDate: '2026-12-05');
          }),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const DragonTigerPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('游资榜'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('章盟主'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('+10.00%'));
    await tester.pumpAndSettle();

    expect(find.text('该游资净买'), findsOneWidget);
    expect(find.text('该游资净买占比'), findsOneWidget);
    expect(find.text('+3.75%'), findsOneWidget);
    expect(find.text('机构净买'), findsOneWidget);
    expect(find.text('进入个股详情'), findsOneWidget);
  });

  testWidgets('龙虎榜：点击行打开详情弹层并可进入个股详情', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dragonTigerListProvider.overrideWith(
            (ref, boardType) async => const DragonTigerList(
              tradeDate: '2026-12-05',
              stockCount: 1,
              stocks: [
                DragonTigerStock(
                  thscode: '300308.SZ',
                  name: '中际旭创',
                  change: 0.1,
                  netValue: 120000000,
                  netRate: 0.085,
                  limitReason: '日涨幅达到 15% 的前 5 只证券',
                  rangeDays: 3,
                  hotRank: 12,
                  buyValue: 300000000,
                  sellValue: 180000000,
                  amount: 4200000000,
                  hotMoneyNetValue: 60000000,
                  orgNetValue: 48000000,
                  orgNetRate: 0.033,
                  orgBuyNum: 3,
                  orgSellNum: 2,
                  concepts: ['光模块', 'CPO'],
                ),
              ],
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const DragonTigerPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('机构榜'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('+10.00%'));
    await tester.pumpAndSettle();

    expect(find.text('上榜原因'), findsOneWidget);
    expect(find.text('统计区间'), findsOneWidget);
    expect(find.text('机构净买占比'), findsOneWidget);
    expect(find.text('+3.30%'), findsOneWidget);
    expect(find.text('光模块、CPO'), findsOneWidget);
    expect(find.text('进入个股详情'), findsOneWidget);
  });

  testWidgets('龙虎榜机构榜：窄屏长数值不溢出', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dragonTigerListProvider.overrideWith(
            (ref, boardType) async => const DragonTigerList(
              tradeDate: '2026-12-05',
              boardType: 'org',
              stockCount: 1,
              stocks: [
                DragonTigerStock(
                  thscode: '600519.SH',
                  name: '贵州茅台',
                  change: 0.1,
                  netValue: 12345678901,
                  buyValue: 9876543210,
                  sellValue: 2469135789,
                  orgNetValue: -1234567890,
                  orgBuyNum: 3,
                ),
              ],
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const DragonTigerPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('机构榜'));
    await tester.pumpAndSettle();

    // 多个长数值在窄屏下应换行而不是右侧溢出。
    expect(tester.takeException(), isNull);
    expect(find.textContaining('机构净买 -'), findsOneWidget);
  });
}
