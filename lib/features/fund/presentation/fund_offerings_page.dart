import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/app_error.dart';
import '../../../core/models/fund_extra.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/fund_extra_providers.dart';

/// 新发基金列表（`GET /api/fund/offerings/list?subscribe=active`）。
class FundOfferingsPage extends StatelessWidget {
  const FundOfferingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(titleSpacing: 0, title: const Text('新发基金')),
      body: const FundOfferingsView(),
    );
  }
}

class FundOfferingsView extends ConsumerWidget {
  const FundOfferingsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final offerings = ref.watch(fundOfferingsProvider);
    return offerings.when(
      loading: () => const LoadingView(message: '正在加载新发基金…'),
      error: (error, _) => ErrorView(
        error: error is AppException ? error.error : const NetworkError(),
        onRetry: () => ref.invalidate(fundOfferingsProvider),
      ),
      data: (items) => items.isEmpty
          ? const EmptyView(title: '暂无新发基金', message: '当前没有正在募集的基金')
          : RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(fundOfferingsProvider);
                await ref.read(fundOfferingsProvider.future);
              },
              child: ListView.separated(
                padding: const EdgeInsets.all(AppSpacing.lg),
                physics: const AlwaysScrollableScrollPhysics(),
                itemCount: items.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpacing.sm),
                itemBuilder: (context, index) =>
                    _OfferingRow(offering: items[index], palette: palette),
              ),
            ),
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
                    style: TextStyle(fontSize: 12, color: palette.muted),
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
