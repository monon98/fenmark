import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/settings/application/throttle_prefs.dart';
import '../../l10n/l10n.dart';
import '../tokens/tokens.dart';

/// 列表封面/配图：受「网络节流」开关控制。
///
/// - 节流关闭（默认）：直接加载，与原 `Image.network` 行为一致；
/// - 节流开启：先显示占位，点按后才真正发起请求，避免列表滚动时批量下载；
/// - 加载失败一律隐藏（资讯图片经常 403/过期，不留破图）。
class ThrottledImage extends ConsumerStatefulWidget {
  const ThrottledImage({
    super.key,
    required this.url,
    required this.width,
    required this.height,
    this.borderRadius,
    this.fit = BoxFit.cover,
  });

  final String url;
  final double width;
  final double height;
  final BorderRadius? borderRadius;
  final BoxFit fit;

  @override
  ConsumerState<ThrottledImage> createState() => _ThrottledImageState();
}

class _ThrottledImageState extends ConsumerState<ThrottledImage> {
  /// 节流开启时，用户是否已点按要求加载这一张。
  bool _requested = false;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final throttled = ref.watch(throttleModeProvider).valueOrNull ?? false;
    final radius = widget.borderRadius ?? AppRadius.smAll;

    final Widget content;
    if (throttled && !_requested) {
      content = InkWell(
        onTap: () => setState(() => _requested = true),
        child: Container(
          width: widget.width,
          height: widget.height,
          color: palette.panel2,
          alignment: Alignment.center,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.image_outlined, size: 18, color: palette.muted),
              const SizedBox(height: AppSpacing.xs),
              Text(
                L10n.current.sharedTapToLoad,
                style: TextStyle(color: palette.muted, fontSize: 10),
              ),
            ],
          ),
        ),
      );
    } else {
      content = Image.network(
        widget.url,
        width: widget.width,
        height: widget.height,
        fit: widget.fit,
        errorBuilder: (_, _, _) =>
            SizedBox(width: widget.width, height: widget.height),
      );
    }

    return ClipRRect(borderRadius: radius, child: content);
  }
}
