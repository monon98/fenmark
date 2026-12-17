import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import 'app_button.dart';
import 'app_dialog.dart';

/// 弹出单行名称输入对话框，确认返回 trim 后的文本，取消返回 `null`。
Future<String?> showNameInputDialog(
  BuildContext context, {
  required String title,
  String? hint,
  String? initial,
}) {
  return showDialog<String>(
    context: context,
    builder: (dialogContext) =>
        NameInputDialog(title: title, hint: hint, initial: initial),
  );
}

/// 名称输入对话框。
///
/// 对话框自己持有 [TextEditingController] 并在自身 dispose 时释放：
/// 若在 `showDialog` future 返回后立即释放，退场动画仍会重建 TextField，
/// 触发 "A TextEditingController was used after being disposed"。
class NameInputDialog extends StatefulWidget {
  const NameInputDialog({
    super.key,
    required this.title,
    this.initial,
    this.hint,
  });

  final String title;
  final String? initial;
  final String? hint;

  @override
  State<NameInputDialog> createState() => _NameInputDialogState();
}

class _NameInputDialogState extends State<NameInputDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initial ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() => Navigator.of(context).pop(_controller.text.trim());

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      title: widget.title,
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 12,
        decoration: InputDecoration(
          hintText: widget.hint ?? L10n.current.sharedGroupNameHint,
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        AppButton(
          L10n.current.commonCancel,
          variant: AppButtonVariant.secondary,
          onPressed: () => Navigator.of(context).pop(),
        ),
        AppButton(L10n.current.commonConfirm, onPressed: _submit),
      ],
    );
  }
}
