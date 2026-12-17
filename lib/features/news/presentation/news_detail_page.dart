import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../shared/widgets/state_views.dart';
import '../../../core/error/app_error.dart';
import '../../../core/models/news_article.dart';
import '../../../core/utils/formatters.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/max_content_width.dart';
import '../../../shared/widgets/throttle_guard.dart';
import '../application/news_providers.dart';
import 'web_page.dart';
import '../../../shared/widgets/top_toast.dart';
import '../../../shared/share/share_sheet.dart';
import '../../../shared/share/share_summary.dart';

/// 资讯详情：用文章 URL 末段密文调 `article/detail`。
///
/// 正文接口只认新版密文 id（如 `d99f...shtml`）；专题页（`DEEP_TOPIC`）
/// 和旧版 `c682566591.shtml` 没有可展开的正文，此时展示原始原因并提供
/// 「在浏览器打开」，不再只给「复制链接」。
class NewsDetailPage extends ConsumerWidget {
  const NewsDetailPage({super.key, required this.article});

  final NewsArticle article;

  static String? encodedSeqOf(String url) => newsEncodedSeqOf(url);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final encodedSeq = encodedSeqOf(article.url);
    if (encodedSeq == null) {
      return _InfoDetail(
        article: article,
        reason: article.url.contains('/deep-topic/')
            ? L10n.current.newsDetailTopicUnavailable
            : L10n.current.newsDetailLegacyUnavailable,
      );
    }
    return ref
        .watch(articleDetailProvider(encodedSeq))
        .when(
          loading: () => Scaffold(
            appBar: AppBar(
              titleSpacing: 0,
              title: Text(L10n.current.newsDetailTitle),
            ),
            body: MaxContentWidth(
              child: LoadingView(message: L10n.current.newsDetailLoading),
            ),
          ),
          error: (error, _) => _InfoDetail(
            article: article,
            reason: _describe(error),
            onRetry: () => ref.invalidate(articleDetailProvider(encodedSeq)),
          ),
          data: (detail) => _ReadableDetail(article: article, detail: detail),
        );
  }

  static String _describe(Object error) {
    if (error is AppException) {
      final cause = error.error;
      if (cause is BusinessError) {
        return L10n.current.newsDetailApiFailed(cause.code, cause.message);
      }
      return L10n.current.newsDetailLoadFailed(cause.userMessage);
    }
    return L10n.current.newsDetailLoadFailed('$error');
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
        titleSpacing: 0,
        title: Text(L10n.current.newsDetailTitle),
        actions: [
          IconButton(
            tooltip: L10n.current.newsShare,
            icon: const Icon(Icons.share_rounded),
            onPressed: () => _shareArticle(context, article),
          ),
          IconButton(
            tooltip: L10n.current.newsOpenInBrowser,
            icon: const Icon(Icons.open_in_browser_rounded),
            onPressed: () => _openInBrowser(context, article.url),
          ),
          IconButton(
            tooltip: L10n.current.newsCopyOriginalLink,
            icon: const Icon(Icons.link_rounded),
            onPressed: () => _copyLink(context, article.url),
          ),
        ],
      ),
      body: MaxContentWidth(
        child: ListView(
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
              _EmptyBody(summary: detail.summary, url: article.url)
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
            Text(
              L10n.current.newsDetailDisclaimer,
              style: textTheme.bodySmall?.copyWith(
                color: palette.muted,
                height: 1.6,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyBody extends StatelessWidget {
  const _EmptyBody({required this.summary, required this.url});

  final String summary;
  final String url;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (summary.isNotEmpty) ...[
          Text(
            summary,
            style: textTheme.bodyLarge?.copyWith(
              color: palette.text,
              height: 1.7,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        Text(
          summary.isEmpty
              ? L10n.current.newsEmptyBody
              : L10n.current.newsSummaryOnly,
          style: textTheme.bodyMedium?.copyWith(color: palette.muted),
        ),
        const SizedBox(height: AppSpacing.md),
        if (isHttpUrl(url))
          FilledButton.icon(
            onPressed: () {
              if (blockWebUnderThrottle(context)) return;
              context.push('/news/web', extra: url);
            },
            icon: const Icon(Icons.article_outlined, size: 18),
            label: Text(L10n.current.newsReadOriginalInApp),
          ),
        if (isHttpUrl(url)) const SizedBox(height: AppSpacing.sm),
        OutlinedButton.icon(
          onPressed: () => _openInBrowser(context, url),
          icon: const Icon(Icons.open_in_browser_rounded, size: 18),
          label: Text(L10n.current.newsOpenOriginalInBrowser),
        ),
      ],
    );
  }
}

class _InfoDetail extends StatelessWidget {
  const _InfoDetail({
    required this.article,
    required this.reason,
    this.onRetry,
  });

  final NewsArticle article;
  final String reason;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(L10n.current.newsDetailTitle),
        actions: [
          IconButton(
            tooltip: L10n.current.newsShare,
            icon: const Icon(Icons.share_rounded),
            onPressed: () => _shareArticle(context, article),
          ),
        ],
      ),
      body: MaxContentWidth(
        child: ListView(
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
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: palette.panel2,
                borderRadius: AppRadius.mdAll,
              ),
              child: Text(
                reason,
                style: textTheme.bodyMedium?.copyWith(color: palette.muted),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              onPressed: () => _openInBrowser(context, article.url),
              icon: const Icon(Icons.open_in_browser_rounded, size: 18),
              label: Text(L10n.current.newsOpenInBrowser),
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              onPressed: () => _copyLink(context, article.url),
              icon: const Icon(Icons.link_rounded, size: 18),
              label: Text(L10n.current.newsCopyLink),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: AppSpacing.sm),
              TextButton(
                onPressed: onRetry,
                child: Text(L10n.current.newsReload),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            Text(
              article.url,
              style: textTheme.bodySmall?.copyWith(color: palette.muted),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _openInBrowser(BuildContext context, String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null || !uri.hasScheme) {
    _toast(context, L10n.current.newsInvalidLink(url));
    return;
  }
  try {
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!context.mounted) return;
    if (!ok) _toast(context, L10n.current.newsNoBrowser);
  } on Object catch (error) {
    if (!context.mounted) return;
    _toast(context, L10n.current.newsOpenFailed('$error'));
  }
}

Future<void> _copyLink(BuildContext context, String url) async {
  await Clipboard.setData(ClipboardData(text: url));
  if (context.mounted) _toast(context, L10n.current.newsLinkCopied);
}

Future<void> _shareArticle(BuildContext context, NewsArticle article) {
  return showShareSheet(
    context: context,
    summary: newsShareSummary(
      title: article.title,
      url: article.url,
      source: article.source,
    ),
    label: L10n.current.newsShareSummaryLabel,
  );
}

void _toast(BuildContext context, String message) {
  if (!context.mounted) return;
  showAppNotice(context, message);
}
