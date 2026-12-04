import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/app_error.dart';
import '../../../core/models/news_article.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/tokens/tokens.dart';
import '../application/news_providers.dart';

/// 资讯详情：用文章 URL 末段密文调 `article/detail`，站内展开正文。
///
/// 无密文（如 `c682566591.shtml`）或接口失败时回退到「复制原文链接」。
class NewsDetailPage extends ConsumerWidget {
  const NewsDetailPage({super.key, required this.article});

  final NewsArticle article;

  static String? encodedSeqOf(String url) {
    final match = RegExp(r'/([0-9a-zA-Z]{6,})\.shtml').firstMatch(url);
    return match?.group(1);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final encodedSeq = encodedSeqOf(article.url);
    if (encodedSeq == null) {
      return _FallbackDetail(article: article, message: '这条资讯没有可展开的正文，请查看原文。');
    }
    return ref
        .watch(articleDetailProvider(encodedSeq))
        .when(
          loading: () => Scaffold(
            appBar: AppBar(title: const Text('资讯详情')),
            body: const Center(child: CircularProgressIndicator()),
          ),
          error: (error, _) => _FallbackDetail(
            article: article,
            message: error is AppError
                ? '正文加载失败：${error.userMessage}'
                : '正文加载失败，请稍后重试。',
          ),
          data: (detail) => _ReadableDetail(article: article, detail: detail),
        );
  }
}

class _ReadableDetail extends StatelessWidget {
  const _ReadableDetail({required this.article, required this.detail});

  final NewsArticle article;
  final NewsArticleDetail detail;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final paragraphs = detail.paragraphs;
    return Scaffold(
      appBar: AppBar(
        title: const Text('资讯详情'),
        actions: [
          IconButton(
            tooltip: '复制原文链接',
            icon: const Icon(Icons.link_rounded),
            onPressed: () => _copyLink(context, article.url),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.page),
        children: [
          Text(
            detail.title.isEmpty ? article.title : detail.title,
            style: textTheme.headlineSmall?.copyWith(
              color: palette.text,
              fontWeight: FontWeight.w700,
              height: 1.4,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            [
              if (detail.source.isNotEmpty) detail.source,
              Fmt.msDateTime(detail.publishTimeMs),
              if (detail.author.isNotEmpty) detail.author,
            ].join(' · '),
            style: textTheme.bodySmall?.copyWith(color: palette.muted),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (paragraphs.isEmpty)
            Text(
              '正文为空，请查看原文。',
              style: textTheme.bodyMedium?.copyWith(color: palette.muted),
            )
          else
            for (final paragraph in paragraphs) ...[
              Text(
                paragraph,
                style: textTheme.bodyLarge?.copyWith(
                  color: palette.text,
                  height: 1.7,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
          const SizedBox(height: AppSpacing.xl),
          const Text(
            '正文为第三方内容，观点仅供参考，不构成投资建议。',
            style: TextStyle(fontSize: 12, height: 1.6),
          ),
        ],
      ),
    );
  }
}

class _FallbackDetail extends StatelessWidget {
  const _FallbackDetail({required this.article, required this.message});

  final NewsArticle article;
  final String message;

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
            article.sourceCreatedAt,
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
          Text(
            message,
            style: textTheme.bodyMedium?.copyWith(color: palette.muted),
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton.icon(
            onPressed: () => _copyLink(context, article.url),
            icon: const Icon(Icons.link_rounded, size: 18),
            label: const Text('复制原文链接'),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            article.url,
            style: textTheme.bodySmall?.copyWith(color: palette.muted),
          ),
        ],
      ),
    );
  }
}

Future<void> _copyLink(BuildContext context, String url) async {
  await Clipboard.setData(ClipboardData(text: url));
  if (context.mounted) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('原文链接已复制')));
  }
}
