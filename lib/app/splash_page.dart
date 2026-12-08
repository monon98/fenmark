import 'package:flutter/material.dart';

import '../shared/tokens/app_palette.dart';
import '../shared/tokens/app_radius.dart';
import '../shared/tokens/app_spacing.dart';
import '../shared/widgets/state_views.dart';

/// 启动过渡页：安全存储读取 Key 之前停在这里，避免数据页先发出无 Key 请求。
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Scaffold(
      backgroundColor: palette.bg,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: AppSpacing.xxl,
              height: AppSpacing.xxl,
              decoration: BoxDecoration(
                color: palette.brand,
                borderRadius: AppRadius.lgAll,
              ),
              child: Icon(
                Icons.show_chart_rounded,
                size: AppSpacing.xl - AppSpacing.xs,
                color: palette.bg,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text('FinPulse', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.lg),
            const AppSpinner(),
          ],
        ),
      ),
    );
  }
}
