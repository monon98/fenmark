import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../tokens/tokens.dart';

/// 统一搜索输入框：搜索页、指数成分股、自选等入口共用。
///
/// 外观与设计 Token 对齐（面板底色、圆角 md、边线 line、聚焦 brand），
/// 自带前置搜索图标与「清空」按钮，避免各页面各写一套 InputDecoration。
class AppSearchField extends StatefulWidget {
  const AppSearchField({
    super.key,
    this.controller,
    required this.hintText,
    this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
  });

  /// 外部控制器；不传时组件自持并在 dispose 时释放。
  final TextEditingController? controller;
  final String hintText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;

  @override
  State<AppSearchField> createState() => _AppSearchFieldState();
}

class _AppSearchFieldState extends State<AppSearchField> {
  late final TextEditingController _controller =
      widget.controller ?? TextEditingController();
  late final bool _ownsController = widget.controller == null;

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _clear() {
    _controller.clear();
    widget.onChanged?.call('');
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _controller,
      builder: (context, value, _) {
        return TextField(
          controller: _controller,
          autofocus: widget.autofocus,
          textInputAction: TextInputAction.search,
          onChanged: widget.onChanged,
          onSubmitted: widget.onSubmitted,
          style: TextStyle(color: palette.text, fontSize: 15),
          decoration: InputDecoration(
            hintText: widget.hintText,
            hintStyle: TextStyle(color: palette.muted, fontSize: 14),
            prefixIcon: Icon(
              Icons.search_rounded,
              size: 20,
              color: palette.muted,
            ),
            suffixIcon: value.text.isEmpty
                ? null
                : IconButton(
                    tooltip: L10n.current.sharedClear,
                    onPressed: _clear,
                    icon: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: palette.muted,
                    ),
                  ),
            filled: true,
            fillColor: palette.panel2,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(vertical: 10),
            border: OutlineInputBorder(
              borderRadius: AppRadius.mdAll,
              borderSide: BorderSide(color: palette.line),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: AppRadius.mdAll,
              borderSide: BorderSide(color: palette.line),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: AppRadius.mdAll,
              borderSide: BorderSide(color: palette.brand),
            ),
          ),
        );
      },
    );
  }
}
