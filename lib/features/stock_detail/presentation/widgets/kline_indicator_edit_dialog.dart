import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/l10n.dart';
import '../../../../shared/tokens/tokens.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_dialog.dart';
import '../../application/kline_indicators.dart';
import '../../application/kline_indicator_prefs.dart';
import 'kline_indicator_input.dart';
import 'kline_indicator_legend.dart';

/// 长按指标打开的通用参数弹层；保存成功返回 `true`。
Future<bool> showKlineIndicatorParamsDialog(
  BuildContext context,
  WidgetRef ref,
  IndicatorId id,
) async {
  if (indicatorMeta(id).fields.isEmpty) return false;
  final initial =
      ref.read(klineIndicatorSettingsProvider).valueOrNull ??
      KlineIndicatorSettings.defaults;
  final saved = await showDialog<bool>(
    context: context,
    builder: (_) => _KlineIndicatorParamsDialog(initial: initial, id: id),
  );
  return saved ?? false;
}

class _KlineIndicatorParamsDialog extends ConsumerStatefulWidget {
  const _KlineIndicatorParamsDialog({required this.initial, required this.id});

  final KlineIndicatorSettings initial;
  final IndicatorId id;

  @override
  ConsumerState<_KlineIndicatorParamsDialog> createState() =>
      _KlineIndicatorParamsDialogState();
}

class _KlineIndicatorParamsDialogState
    extends ConsumerState<_KlineIndicatorParamsDialog> {
  late final Map<String, TextEditingController> _controllers = {
    for (final entry in initialIndicatorFieldTexts(
      widget.id,
      widget.initial.paramsOf(widget.id),
    ).entries)
      entry.key: TextEditingController(text: entry.value),
  };
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final l = L10n.current;
    final texts = <String, String>{
      for (final entry in _controllers.entries) entry.key: entry.value.text,
    };
    final current =
        ref.read(klineIndicatorSettingsProvider).valueOrNull ?? widget.initial;
    final parsed = parseIndicatorFieldTexts(widget.id, texts);
    if (parsed == null) {
      setState(() => _error = l.stockIndicatorInvalidRow);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final next = current.copyWith(
      params: {...current.params, widget.id: parsed},
    );
    try {
      await ref.read(klineIndicatorSettingsProvider.notifier).save(next);
      if (mounted) Navigator.of(context).pop(true);
    } on Object {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = l.stockSaveFailed;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final l = L10n.current;
    final meta = indicatorMeta(widget.id);
    final title = widget.id == IndicatorId.ma
        ? l.stockIndicatorMaLabel
        : widget.id == IndicatorId.macd
        ? l.stockIndicatorMacdLabel
        : '${indicatorDisplayName(widget.id)} ${l.stockIndicatorParamsTitle}';
    return AppDialog(
      title: title,
      keyboardCompact: true,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (meta.fields.length == 1)
            _field(context, meta.fields.first, palette, l)
          else
            LayoutBuilder(
              builder: (context, constraints) {
                const spacing = AppSpacing.xs;
                final fitsRow =
                    constraints.maxWidth >=
                    meta.fields.length * 84 +
                        (meta.fields.length - 1) * spacing;
                if (fitsRow) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = 0; i < meta.fields.length; i++) ...[
                        if (i > 0) const SizedBox(width: spacing),
                        Expanded(
                          child: _field(context, meta.fields[i], palette, l),
                        ),
                      ],
                    ],
                  );
                }
                return Wrap(
                  spacing: spacing,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final field in meta.fields)
                      SizedBox(
                        width: (constraints.maxWidth - spacing) / 2,
                        child: _field(context, field, palette, l),
                      ),
                  ],
                );
              },
            ),
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              _error!,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: palette.warningText),
            ),
          ],
        ],
      ),
      actions: [
        AppButton(
          l.commonCancel,
          variant: AppButtonVariant.text,
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
        ),
        AppButton(
          l.commonSave,
          loading: _saving,
          onPressed: _saving ? null : _save,
        ),
      ],
    );
  }

  Widget _field(
    BuildContext context,
    IndicatorParamField field,
    AppPalette palette,
    AppLocalizations l,
  ) {
    return TextField(
      key: ValueKey('indicator-dialog-field-${widget.id.name}-${field.key}'),
      controller: _controllers[field.key],
      autofocus: indicatorMeta(widget.id).fields.first.key == field.key,
      keyboardType: TextInputType.numberWithOptions(
        decimal: field.type == IndicatorParamType.doubleValue,
      ),
      inputFormatters: [
        FilteringTextInputFormatter.allow(
          RegExp(
            field.type == IndicatorParamType.intList
                ? r'[0-9,，\s]'
                : field.type == IndicatorParamType.doubleValue
                ? r'[0-9.，]'
                : r'[0-9]',
          ),
        ),
      ],
      style: Theme.of(context).textTheme.bodyMedium
          ?.copyWith(color: palette.text),
      decoration: InputDecoration(
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.md,
        ),
        labelText: indicatorFieldLabel(field),
        labelStyle: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: palette.muted),
        helperText: field.type == IndicatorParamType.intList
            ? l.stockIndicatorParamsHint
            : null,
        helperMaxLines: 2,
        helperStyle: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: palette.muted),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.smAll,
          borderSide: BorderSide(color: palette.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.smAll,
          borderSide: BorderSide(color: palette.brand),
        ),
      ),
    );
  }
}
