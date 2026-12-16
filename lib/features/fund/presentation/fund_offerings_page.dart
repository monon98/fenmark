import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/app_error.dart';
import '../../../core/models/fund_extra.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/app_filter_chip.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/fund_extra_providers.dart';
import '../../../shared/widgets/max_content_width.dart';

/// 基金募集（`GET /api/fund/offerings/list?subscribe=active|upcoming`）。
class FundOfferingsPage extends StatelessWidget {
  const FundOfferingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(titleSpacing: 0, title: const Text('基金募集')),
      body: const MaxContentWidth(child: FundOfferingsView()),
    );
  }
}

class FundOfferingsView extends ConsumerStatefulWidget {
  const FundOfferingsView({super.key});

  @override
  ConsumerState<FundOfferingsView> createState() => _FundOfferingsViewState();
}

class _FundOfferingsViewState extends ConsumerState<FundOfferingsView> {
  FundOfferingStatus _status = FundOfferingStatus.active;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final offerings = ref.watch(fundOfferingsProvider(_status));
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          child: Row(
            children: [
              for (final status in FundOfferingStatus.values) ...[
                AppFilterChip(
                  label: status.label,
                  selected: status == _status,
                  onTap: () => setState(() => _status = status),
                ),
                if (status != FundOfferingStatus.values.last)
                  const SizedBox(width: AppSpacing.sm),
              ],
            ],
          ),
        ),
        Expanded(
          child: offerings.when(
            loading: () => const LoadingView(message: '正在加载基金募集列表…'),
            error: (error, _) => ErrorView(
              error: error is AppException ? error.error : const NetworkError(),
              onRetry: () => ref.invalidate(fundOfferingsProvider(_status)),
            ),
            data: (items) => items.isEmpty
                ? EmptyView(
                    title: '暂无${_status.label}的基金',
                    message: _status == FundOfferingStatus.active
                        ? '当前没有正在募集的基金'
                        : '当前没有即将募集的基金',
                  )
                : RefreshIndicator(
                    onRefresh: () async {
                      ref.invalidate(fundOfferingsProvider(_status));
                      await ref.read(fundOfferingsProvider(_status).future);
                    },
                    child: ListView.separated(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: items.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (context, index) => _OfferingRow(
                        offering: items[index],
                        palette: palette,
                      ),
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

class _OfferingRow extends StatelessWidget {
  const _OfferingRow({required this.offering, required this.palette});

  final FundOffering offering;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    final code = offering.thscode.isNotEmpty
        ? offering.thscode
        : (offering.ticker ?? '');
    return InkWell(
      onTap: code.isEmpty ? null : () => context.push('/fund/$code'),
      borderRadius: AppRadius.mdAll,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: palette.panel,
          borderRadius: AppRadius.mdAll,
          border: Border.all(color: palette.line),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    code,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    _range(offering.startMs, offering.endMs),
                    style: TextStyle(
                      fontSize: AppTextStyles.captionSize,
                      color: palette.muted,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, size: 18, color: palette.muted),
          ],
        ),
      ),
    );
  }

  String _range(int? startMs, int? endMs) {
    String format(int? ms) {
      if (ms == null) return '--';
      final at = DateTime.fromMillisecondsSinceEpoch(ms);
      final month = at.month.toString().padLeft(2, '0');
      final day = at.day.toString().padLeft(2, '0');
      return '${at.year}-$month-$day';
    }

    return '募集期 ${format(startMs)} ~ ${format(endMs)}';
  }
}
