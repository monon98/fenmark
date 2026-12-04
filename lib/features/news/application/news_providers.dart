import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/models/news_article.dart';

/// 资讯页三个标签：要闻 / 公司 / 市场（对应 `tab_id` 1/2/3）。
enum NewsTab {
  headlines('要闻', 1),
  company('公司', 2),
  market('市场', 3);

  const NewsTab(this.label, this.tabId);

  final String label;
  final int tabId;
}

/// 单个标签下的热门资讯；失败向上抛，由页面展示 ErrorView。
final newsFeedProvider = FutureProvider.autoDispose
    .family<List<NewsArticle>, NewsTab>((ref, tab) {
      return ref.watch(hithinkClientProvider).fetchHotTopics(tabId: tab.tabId);
    });
