import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:fenmark/features/settings/data/export_saver.dart';
import 'package:fenmark/shared/tokens/tokens.dart';
import 'package:fenmark/shared/widgets/app_sheet.dart';
import 'package:fenmark/shared/widgets/top_toast.dart';

/// 展示分享弹层：复制摘要，以及可选的「保存截图到下载」。
///
/// [onSaveScreenshot] 为空时不显示截图项（如资讯详情只复制标题+链接）。
Future<void> showShareSheet({
  required BuildContext context,
  required String summary,
  String label = '摘要',
  Future<SavedExport?> Function()? onSaveScreenshot,
}) async {
  final action = await showAppSheet<String>(
    context: context,
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.xs,
          AppSpacing.page,
          AppSpacing.sm,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppSheetTitle(title: '分享'),
            ListTile(
              leading: const Icon(Icons.copy_rounded),
              title: Text('复制$label'),
              onTap: () => Navigator.of(sheetContext).pop('copy'),
            ),
            if (onSaveScreenshot != null)
              ListTile(
                leading: const Icon(Icons.download_rounded),
                title: const Text('保存截图到「下载」'),
                onTap: () => Navigator.of(sheetContext).pop('screenshot'),
              ),
            ListTile(
              leading: const Icon(Icons.close_rounded),
              title: const Text('取消'),
              onTap: () => Navigator.of(sheetContext).pop(),
            ),
          ],
        ),
      ),
    ),
  );
  if (!context.mounted || action == null) {
    return;
  }
  if (action == 'copy') {
    await Clipboard.setData(ClipboardData(text: summary));
    if (context.mounted) {
      showAppNotice(context, '已复制$label，可粘贴分享');
    }
    return;
  }
  if (action == 'screenshot' && onSaveScreenshot != null) {
    try {
      final saved = await onSaveScreenshot();
      if (!context.mounted) {
        return;
      }
      if (saved == null) {
        showAppNotice(context, '截图保存失败，请重试', success: false);
      } else {
        showAppNotice(context, '截图已保存到${saved.location}');
      }
    } on Object {
      if (context.mounted) {
        showAppNotice(context, '截图保存失败，请重试', success: false);
      }
    }
  }
}
