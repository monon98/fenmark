import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:fenmark/features/settings/data/export_saver.dart';
import 'package:fenmark/shared/tokens/tokens.dart';
import 'package:fenmark/shared/widgets/app_sheet.dart';
import 'package:fenmark/shared/widgets/top_toast.dart';

import '../../l10n/l10n.dart';

/// 展示分享弹层：复制摘要，以及可选的「保存截图」。
///
/// [onSaveScreenshot] 为空时不显示截图项（如资讯详情只复制标题+链接）。
/// [label] 为空时使用默认的「摘要」。
Future<void> showShareSheet({
  required BuildContext context,
  required String summary,
  String? label,
  Future<SavedExport?> Function()? onSaveScreenshot,
}) async {
  final action = await showAppSheet<String>(
    context: context,
    builder: (sheetContext) {
      final shareLabel = label ?? L10n.current.sharedShareDefaultLabel;
      return SafeArea(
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
              AppSheetTitle(title: L10n.current.sharedShareTitle),
              ListTile(
                contentPadding: EdgeInsets.zero,
                trailing: const Icon(Icons.copy_rounded),
                title: Text(L10n.current.sharedShareCopyLabel(shareLabel)),
                onTap: () => Navigator.of(sheetContext).pop('copy'),
              ),
              if (onSaveScreenshot != null)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  trailing: const Icon(Icons.download_rounded),
                  title: Text(L10n.current.sharedSaveScreenshot),
                  onTap: () => Navigator.of(sheetContext).pop('screenshot'),
                ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                trailing: const Icon(Icons.close_rounded),
                title: Text(L10n.current.commonCancel),
                onTap: () => Navigator.of(sheetContext).pop(),
              ),
            ],
          ),
        ),
      );
    },
  );
  if (!context.mounted || action == null) {
    return;
  }
  if (action == 'copy') {
    await Clipboard.setData(ClipboardData(text: summary));
    if (context.mounted) {
      final shareLabel = label ?? L10n.current.sharedShareDefaultLabel;
      showAppNotice(context, L10n.current.sharedShareCopiedNotice(shareLabel));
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
        showAppNotice(
          context,
          L10n.current.sharedScreenshotSaveFailed,
          success: false,
        );
      } else {
        showAppNotice(
          context,
          L10n.current.sharedScreenshotSavedTo(saved.location),
        );
      }
    } on ExportCanceledException {
      return;
    } on Object {
      if (context.mounted) {
        showAppNotice(
          context,
          L10n.current.sharedScreenshotSaveFailed,
          success: false,
        );
      }
    }
  }
}
