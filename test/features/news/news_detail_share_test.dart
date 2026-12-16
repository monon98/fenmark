import 'package:fenmark/app/theme/app_theme.dart';
import 'package:fenmark/core/models/news_article.dart';
import 'package:fenmark/features/news/presentation/news_detail_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('资讯详情（无正文兜底）：顶栏分享复制摘要', (tester) async {
    final copied = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            final args = call.arguments as Map<Object?, Object?>;
            copied.add(args['text'] as String? ?? '');
          }
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );
    const article = NewsArticle(
      id: 'a1',
      title: '测试资讯标题',
      url: 'https://example.com/old-page.html',
      source: '同花顺',
    );
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const NewsDetailPage(article: article),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('分享'), findsOneWidget);
    await tester.tap(find.byTooltip('分享'));
    await tester.pumpAndSettle();
    expect(find.text('分享'), findsOneWidget);
    expect(find.text('复制资讯摘要'), findsOneWidget);
    expect(find.text('保存截图到「下载」'), findsNothing);

    await tester.tap(find.text('复制资讯摘要'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(copied, [
      '同花顺｜测试资讯标题\nhttps://example.com/old-page.html\n来源：Fenmark',
    ]);
    expect(find.text('已复制资讯摘要，可粘贴分享'), findsOneWidget);
  });
}
