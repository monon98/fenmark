import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/app_error.dart';
import '../../../core/models/news_article.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/news_providers.dart';
import '../../../shared/widgets/max_content_width.dart';

/// 公告详情与解读（`GET /api/news/notice/detail`）。
///
/// 平台没有公开的公告列表端点，公告序号 `seq` 需由入口页传入。
class NoticeDetailPage extends ConsumerWidget {
  const NoticeDetailPage({super.key, required this.seq});

  final String seq;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(noticeDetailProvider(seq));
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(L10n.current.newsNoticeTitle),
      ),
      body: MaxContentWidth(
        child: detail.when(
          loading: () => const LoadingView(),
          error: (error, _) => ErrorView(
            error: error is AppError ? error : const UnknownError(),
            onRetry: () => ref.invalidate(noticeDetailProvider(seq)),
          ),
          data: (detail) => _NoticeBody(detail: detail, seq: seq),
        ),
      ),
    );
  }
}

class _NoticeBody extends StatelessWidget {
  const _NoticeBody({required this.detail, required this.seq});

  final NewsNoticeDetail detail;
  final String seq;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final meta = [
      if ((detail.reportPeriod ?? '').isNotEmpty) detail.reportPeriod!,
      if (detail.noticeType.isNotEmpty) detail.noticeType,
      L10n.current.newsNoticeSeq(seq),
    ].join(' · ');
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.lg,
        AppSpacing.page,
        AppSpacing.xxl,
      ),
      children: [
        Text(
          detail.title,
          style: textTheme.titleLarge?.copyWith(
            color: palette.text,
            fontWeight: FontWeight.w700,
            height: 1.4,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(meta, style: textTheme.bodySmall?.copyWith(color: palette.muted)),
        const SizedBox(height: AppSpacing.lg),
        if (detail.items.isNotEmpty) ...[
          _SectionTitle(
            text: L10n.current.newsNoticeKeyPoints,
            palette: palette,
            textTheme: textTheme,
          ),
          for (final item in detail.items)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: textTheme.bodyLarge?.copyWith(
                      color: palette.brand,
                      fontWeight: FontWeight.w600,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  for (final paragraph in item.paragraphs)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                      child: Text(
                        paragraph,
                        style: textTheme.bodyMedium?.copyWith(
                          color: palette.textSecondary,
                          height: 1.7,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          Divider(height: AppSpacing.xl, color: palette.line),
        ],
        if (detail.findings.isNotEmpty) ...[
          _SectionTitle(
            text: L10n.current.newsNoticeFindings,
            palette: palette,
            textTheme: textTheme,
          ),
          for (final finding in detail.findings) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    finding.title,
                    style: textTheme.titleSmall?.copyWith(
                      color: palette.text,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  for (final block in finding.blocks) ...[
                    if (block.subTitle.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.xs),
                        child: Text(
                          block.subTitle,
                          style: textTheme.bodyMedium?.copyWith(
                            color: palette.brand,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    for (final paragraph in block.paragraphs)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.xs),
                        child: Text(
                          paragraph,
                          style: textTheme.bodyMedium?.copyWith(
                            color: palette.textSecondary,
                            height: 1.7,
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ],
        if (detail.summaryParagraphs.isNotEmpty) ...[
          Divider(height: AppSpacing.xl, color: palette.line),
          _SectionTitle(
            text: L10n.current.newsNoticeSummary,
            palette: palette,
            textTheme: textTheme,
          ),
          for (final paragraph in detail.summaryParagraphs)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Text(
                paragraph,
                style: textTheme.bodyMedium?.copyWith(
                  color: palette.textSecondary,
                  height: 1.7,
                ),
              ),
            ),
        ],
        if (detail.items.isEmpty &&
            detail.findings.isEmpty &&
            detail.summaryParagraphs.isEmpty)
          Text(
            L10n.current.newsNoticeEmpty,
            style: textTheme.bodyMedium?.copyWith(color: palette.muted),
          ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.text,
    required this.palette,
    required this.textTheme,
  });

  final String text;
  final AppPalette palette;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(
        text,
        style: textTheme.titleMedium?.copyWith(
          color: palette.text,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
