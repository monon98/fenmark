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

/// 全屏侧栏长按单条 MA 周期只修改该条；保存成功返回 `true`。
Future<bool> showKlineMaPeriodDialog(
  BuildContext context,
  WidgetRef ref, {
  required int index,
}) async {
  final initial =
      ref.read(klineIndicatorSettingsProvider).valueOrNull ??
      KlineIndicatorSettings.defaults;
  if (index < 0 || index >= initial.maPeriods.length) return false;
  final saved = await showDialog<bool>(
    context: context,
    builder: (_) => _KlineIndicatorParamsDialog(
      initial: initial,
      id: IndicatorId.ma,
      maIndex: index,
    ),
  );
  return saved ?? false;
}

class _KlineIndicatorParamsDialog extends ConsumerStatefulWidget {
  const _KlineIndicatorParamsDialog({
    required this.initial,
    required this.id,
    this.maIndex,
  });

  final KlineIndicatorSettings initial;
  final IndicatorId id;
  final int? maIndex;

  @override
  ConsumerState<_KlineIndicatorParamsDialog> createState() =>
      _KlineIndicatorParamsDialogState();
}

class _KlineIndicatorParamsDialogState
    extends ConsumerState<_KlineIndicatorParamsDialog> {
  late final Map<String, TextEditingController> _controllers =
      widget.maIndex != null
      ? {
          'periods': TextEditingController(
            text: '${widget.initial.maPeriods[widget.maIndex!]}',
          ),
        }
      : {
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
    final IndicatorParams? parsed;
    if (widget.maIndex != null) {
      final value = int.tryParse((texts['periods'] ?? '').trim());
      final candidate = List<int>.of(current.maPeriods);
      if (value == null || widget.maIndex! >= candidate.length) {
        setState(() => _error = l.stockIndicatorInvalidRow);
        return;
      }
      candidate[widget.maIndex!] = value;
      final normalized = parseIndicatorFieldTexts(IndicatorId.ma, {
        'periods': candidate.join(','),
      });
      if (normalized == null ||
          normalized.intsOf('periods').length != candidate.length) {
        setState(() => _error = l.stockIndicatorInvalidRow);
        return;
      }
      parsed = normalized;
    } else {
      parsed = parseIndicatorFieldTexts(widget.id, texts);
    }
    if (parsed == null) {
      setState(() => _error = l.stockIndicatorInvalidRow);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    var next = current.copyWith(params: {...current.params, widget.id: parsed});
    if (widget.id == IndicatorId.ma) {
      final oldPeriods = current.maPeriods;
      final newPeriods = parsed.intsOf('periods');
      final visible = <int>{
        for (final period in current.visibleMaPeriods)
          if (newPeriods.contains(period)) period,
        for (final period in newPeriods)
          if (!oldPeriods.contains(period)) period,
      }.toList()..sort();
      next = next.copyWith(visibleMaPeriods: visible);
    }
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
    final title = widget.maIndex != null
        ? 'MA${widget.initial.maPeriods[widget.maIndex!]} · ${l.stockIndicatorParamsTitle}'
        : widget.id == IndicatorId.ma
        ? l.stockIndicatorMaLabel
        : widget.id == IndicatorId.macd
        ? l.stockIndicatorMacdLabel
        : '${indicatorDisplayName(widget.id)} ${l.stockIndicatorParamsTitle}';
    return AppDialog(
      title: title,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final field in meta.fields) ...[
            TextField(
              key: ValueKey(
                'indicator-dialog-field-${widget.id.name}-${field.key}',
              ),
              controller: _controllers[field.key],
              autofocus: meta.fields.first.key == field.key,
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
            ),
            if (field != meta.fields.last)
              const SizedBox(height: AppSpacing.md),
          ],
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
}
