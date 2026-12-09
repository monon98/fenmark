import 'package:dio/dio.dart';
import 'package:fin_pulse/core/di/providers.dart';
import 'package:fin_pulse/core/models/fund_extra.dart';
import 'package:fin_pulse/core/network/hithink_client.dart';
import 'package:fin_pulse/features/fund/presentation/fund_news_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

FundNewsItem _item(String id, String title) => FundNewsItem(
  id: id,
  title: title,
  source: '测试来源',
  createdAtMs: 1764900000000,
);

class _FakeFundNewsClient extends HithinkFinanceClient {
  _FakeFundNewsClient() : super(dio: Dio());

  final List<String?> requestedOffsets = <String?>[];

  @override
  Future<FundNewsPage> fetchFundNewsPage(
    String thscode, {
    int limit = 20,
    String? offset,
  }) async {
    requestedOffsets.add(offset);
    if (offset == null) {
      return FundNewsPage(
        items: [for (var i = 0; i < 12; i++) _item('$i', '第一页基金新闻 $i')],
        nextOffset: 'cursor-1',
        hasMore: true,
      );
    }
    return FundNewsPage(items: [_item('2', '第二页基金新闻')]);
  }
}

void main() {
  testWidgets('基金资讯全量页：首屏加载，滚动到底追加下一页', (tester) async {
    final client = _FakeFundNewsClient();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [hithinkClientProvider.overrideWithValue(client)],
        child: const MaterialApp(home: FundNewsListPage(thscode: '510300.SH')),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('第一页基金新闻 0'), findsOneWidget);
    expect(find.text('第二页基金新闻'), findsNothing);

    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(find.text('第二页基金新闻'), findsOneWidget);
    expect(client.requestedOffsets, [null, 'cursor-1']);

    // 释放 controller 的 5 分钟保活 Timer，避免测试结束仍有 pending timer。
    await tester.pump(const Duration(minutes: 6));
  });
}
