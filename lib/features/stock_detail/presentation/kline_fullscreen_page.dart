import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/models/quote.dart';
import '../../../shared/tokens/tokens.dart';
import 'widgets/kline_chart.dart';

/// 横屏全屏 K 线页：双击图表进入（详情页内），只支持横屏展示。
///
/// 进入时强制横屏、退出时恢复；图表复用 [PannableKlineChart]，
/// 手势（缩放/平移/点按 tooltip）与详情页一致。
class KlineFullscreenPage extends StatefulWidget {
  const KlineFullscreenPage({
    super.key,
    required this.title,
    required this.bars,
    this.subchart = KlineSubchart.volume,
    this.showMovingAverages = true,
  });

  final String title;
  final List<Quote> bars;
  final KlineSubchart subchart;
  final bool showMovingAverages;

  @override
  State<KlineFullscreenPage> createState() => _KlineFullscreenPageState();
}

class _KlineFullscreenPageState extends State<KlineFullscreenPage> {
  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  }

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Scaffold(
      backgroundColor: palette.bg,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.sm,
                    AppSpacing.sm,
                    AppSpacing.md,
                    AppSpacing.xs,
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(Icons.close_rounded),
                        tooltip: '退出全屏',
                      ),
                      Expanded(
                        child: Text(
                          widget.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(
                                color: palette.text,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ),
                      Text(
                        '共 ${widget.bars.length} 根',
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: palette.muted),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.sm,
                      0,
                      AppSpacing.sm,
                      AppSpacing.sm,
                    ),
                    child: PannableKlineChart(
                      bars: widget.bars,
                      height: constraints.maxHeight,
                      subchart: widget.subchart,
                      showMovingAverages: widget.showMovingAverages,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
