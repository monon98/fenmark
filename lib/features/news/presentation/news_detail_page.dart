import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/models/news_article.dart';
import '../../../shared/tokens/tokens.dart';

/// 资讯详情：站内展示标题/时间/传播链，链接可一键复制。
///
/// 暂不内嵌正文：`article/detail` 还需要 `client_type` 等参数（见计划 4.9），
/// 先用「文案 + 复制原文链接」保证可用，不引 `url_launcher` 依赖。
class NewsDetailPage extends StatelessWidget {
  const NewsDetailPage({super.key, required this.article});

  final NewsArticle article;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('资讯详情')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.page),
        children: [
          Text(
            article.title,
            style: textTheme.headlineSmall?.copyWith(
              color: palette.text,
              fontWeight: FontWeight.w700,
              height: 1.4,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            [
              article.sourceCreatedAt,
              article.type,
            ].where((s) => s.isNotEmpty).join(' · '),
            style: textTheme.bodySmall?.copyWith(color: palette.muted),
          ),
          if (article.propagationChain != null) ...[
            const SizedBox(height: AppSpacing.lg),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: palette.brandSoft,
                borderRadius: AppRadius.mdAll,
              ),
              child: Text(
                article.propagationChain!,
                style: textTheme.bodyMedium?.copyWith(
                  color: palette.brand,
                  height: 1.5,
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          FilledButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: article.url));
              if (context.mounted) {
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(const SnackBar(content: Text('原文链接已复制')));
              }
            },
            icon: const Icon(Icons.link_rounded, size: 18),
            label: const Text('复制原文链接'),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            article.url,
            style: textTheme.bodySmall?.copyWith(color: palette.muted),
          ),
          const SizedBox(height: AppSpacing.xxl),
          const Text(
            '正文为第三方内容，观点仅供参考，不构成投资建议。',
            style: TextStyle(fontSize: 12, height: 1.6),
          ),
        ],
      ),
    );
  }
}
