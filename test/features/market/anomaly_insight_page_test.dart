import 'package:dio/dio.dart';
import 'package:fin_pulse/app/theme/app_theme.dart';
import 'package:fin_pulse/core/models/special_market.dart';
import 'package:fin_pulse/core/network/hithink_client.dart';
import 'package:fin_pulse/core/di/providers.dart';
import 'package:fin_pulse/features/market/application/special_data_providers.dart';
import 'package:fin_pulse/features/market/presentation/anomaly_insight_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _EmptyMonitorClient extends HithinkFinanceClient {
  _EmptyMonitorClient() : super(dio: Dio());

  @override
  Future<AbnormalMonitorPage> fetchAbnormalMonitor({
    AbnMonitorState state = AbnMonitorState.current,
    int page = 1,
    int size = 30,
  }) async => const AbnormalMonitorPage(total: 0);
}

void main() {
  testWidgets('当日解读：渲染原因卡片并可切换标签', (tester) async {
    final requested = <String>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          hithinkClientProvider.overrideWithValue(_EmptyMonitorClient()),
          anomalyAnalysisListProvider.overrideWith((ref, tagCodes) async {
            requested.add(tagCodes);
            return const AnomalyAnalysis(
              timestamp: 1786000000000,
              items: [
                AnomalyItem(
                  stockName: '东华软件',
                  thscode: '002065.SZ',
                  tagName: '大涨',
                  analysisContent: '公司深度参与多地算力中心建设，获得华为生态认证。',
                  keywordList: ['算力租赁', '华为昇腾'],
                ),
              ],
            );
          }),
        ],
        child: MaterialApp(theme: AppTheme.light(), home: const AnomalyPage()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('当日解读'));
    await tester.pumpAndSettle();

    expect(find.text('东华软件'), findsOneWidget);
    expect(find.text('大涨'), findsWidgets);
    expect(find.text('#算力租赁'), findsOneWidget);

    await tester.tap(find.text('涨停'));
    await tester.pumpAndSettle();
    expect(requested.last, 'LIMIT_UP');
  });

  testWidgets('历史回顾：渲染截断提示与资讯卡片', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          hithinkClientProvider.overrideWithValue(_EmptyMonitorClient()),
          anomalyAnalysisListProvider.overrideWith(
            (ref, _) async => const AnomalyAnalysis(items: []),
          ),
          anomalyNewsProvider.overrideWith(
            (ref, query) async => const AnomalyNewsPage(
              items: [
                AnomalyNewsItem(
                  analysisId: '22014442',
                  content: '高位人气股调整，多股跌停。',
                  tagName: '跌停',
                  createTimeMs: 1796088304447,
                ),
              ],
              wasTruncated: true,
            ),
          ),
        ],
        child: MaterialApp(theme: AppTheme.light(), home: const AnomalyPage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('历史回顾'));
    await tester.pumpAndSettle();

    expect(find.text('区间超过 30 天，仅返回前 30 天数据'), findsOneWidget);
    expect(find.text('高位人气股调整，多股跌停。'), findsOneWidget);
    expect(find.text('跌停'), findsWidgets);
  });

  testWidgets('历史回顾：数据源不可用时给出降级提示', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          hithinkClientProvider.overrideWithValue(_EmptyMonitorClient()),
          anomalyAnalysisListProvider.overrideWith(
            (ref, _) async => const AnomalyAnalysis(items: []),
          ),
          anomalyNewsProvider.overrideWith(
            (ref, query) async =>
                throw Exception('5003 Data source unavailable'),
          ),
        ],
        child: MaterialApp(theme: AppTheme.light(), home: const AnomalyPage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('历史回顾'));
    await tester.pumpAndSettle();

    expect(find.text('数据源暂不可用'), findsOneWidget);
    expect(find.text('重试'), findsOneWidget);
  });
}
