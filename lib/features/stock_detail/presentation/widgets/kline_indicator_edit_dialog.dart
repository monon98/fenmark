import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/l10n.dart';
import '../../../../shared/tokens/tokens.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_dialog.dart';
import '../../application/kline_indicator_prefs.dart';

/// 长按某条 MA 按钮时，只编辑这一条均线的周期。
///
/// 返回 `true` 表示保存成功，调用方可重置「全部展示」状态。
Future<bool> showKlineMaPeriodDialog(
  BuildContext context,
  WidgetRef ref, {
  required int index,
}) async {
  final initial =
      ref.read(klineIndicatorSettingsProvider).valueOrNull ??
      KlineIndicatorSettings.defaults;
  if (index < 0 || index >= initial.maPeriods.length) {
    return false;
  }
  final saved = await showDialog<bool>(
    context: context,
    builder: (_) => _KlineMaPeriodDialog(initial: initial, index: index),
  );
  return saved ?? false;
}

/// 长按 MACD 按钮时，只编辑 MACD 的快线/慢线/信号参数。
Future<bool> showKlineMacdDialog(BuildContext context, WidgetRef ref) async {
  final initial =
      ref.read(klineIndicatorSettingsProvider).valueOrNull ??
      KlineIndicatorSettings.defaults;
  final saved = await showDialog<bool>(
    context: context,
    builder: (_) => _KlineMacdDialog(initial: initial),
  );
  return saved ?? false;
}

class _KlineMaPeriodDialog extends ConsumerStatefulWidget {
  const _KlineMaPeriodDialog({required this.initial, required this.index});

  final KlineIndicatorSettings initial;
  final int index;

  @override
  ConsumerState<_KlineMaPeriodDialog> createState() =>
      _KlineMaPeriodDialogState();
}

class _KlineMaPeriodDialogState extends ConsumerState<_KlineMaPeriodDialog> {
  late final TextEditingController _period = TextEditingController(
    text: '${widget.initial.maPeriods[widget.index]}',
  );
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _period.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) {
      return;
    }
    final value = int.tryParse(_period.text.trim());
    if (value == null) {
      setState(() => _error = L10n.current.stockIndicatorMaInteger);
      return;
    }
    final periods = [...widget.initial.maPeriods];
    final others = [...periods]..removeAt(widget.index);
    if (others.contains(value)) {
      setState(() => _error = L10n.current.stockIndicatorMaDuplicate);
      return;
    }
    periods[widget.index] = value;
    final next = widget.initial.copyWith(maPeriods: periods).normalized();
    if (!next.isValid) {
      setState(() => _error = L10n.current.stockIndicatorRangeInvalid);
      return;
    }
    if (next == widget.initial) {
      Navigator.of(context).pop(false);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(klineIndicatorSettingsProvider.notifier).save(next);
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } on Object {
      if (!mounted) {
        return;
      }
      setState(() {
        _saving = false;
        _error = L10n.current.stockSaveFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return AppDialog(
      title: L10n.current.stockKlineMovingAverage,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            L10n.current.stockIndicatorMaLabel,
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: palette.muted),
          ),
          const SizedBox(height: AppSpacing.xs),
          TextField(
            key: const ValueKey('kline-edit-ma-period'),
            controller: _period,
            autofocus: true,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            onSubmitted: (_) => _save(),
            decoration: const InputDecoration(isDense: true, hintText: 'MA'),
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              _error!,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: palette.downText),
            ),
          ],
        ],
      ),
      actions: [
        AppButton(
          L10n.current.commonCancel,
          variant: AppButtonVariant.secondary,
          onPressed: _saving ? null : () => Navigator.of(context).maybePop(),
        ),
        AppButton(L10n.current.commonSave, loading: _saving, onPressed: _save),
      ],
    );
  }
}

class _KlineMacdDialog extends ConsumerStatefulWidget {
  const _KlineMacdDialog({required this.initial});

  final KlineIndicatorSettings initial;

  @override
  ConsumerState<_KlineMacdDialog> createState() => _KlineMacdDialogState();
}

class _KlineMacdDialogState extends ConsumerState<_KlineMacdDialog> {
  late final TextEditingController _fast = TextEditingController(
    text: '${widget.initial.macdFast}',
  );
  late final TextEditingController _slow = TextEditingController(
    text: '${widget.initial.macdSlow}',
  );
  late final TextEditingController _signal = TextEditingController(
    text: '${widget.initial.macdSignal}',
  );
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _fast.dispose();
    _slow.dispose();
    _signal.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) {
      return;
    }
    final fast = int.tryParse(_fast.text.trim());
    final slow = int.tryParse(_slow.text.trim());
    final signal = int.tryParse(_signal.text.trim());
    if (fast == null || slow == null || signal == null) {
      setState(() => _error = L10n.current.stockIndicatorMacdInteger);
      return;
    }
    final next = widget.initial.copyWith(
      macdFast: fast,
      macdSlow: slow,
      macdSignal: signal,
    );
    if (!next.isValid) {
      setState(() => _error = L10n.current.stockIndicatorRangeInvalid);
      return;
    }
    if (next == widget.initial) {
      Navigator.of(context).pop(false);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(klineIndicatorSettingsProvider.notifier).save(next);
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } on Object {
      if (!mounted) {
        return;
      }
      setState(() {
        _saving = false;
        _error = L10n.current.stockSaveFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return AppDialog(
      title: L10n.current.stockIndicatorMacdLabel,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: _MacdEditField(
                  fieldKey: const ValueKey('kline-edit-macd-fast'),
                  label: L10n.current.stockIndicatorMacdFast,
                  controller: _fast,
                  onSubmitted: (_) => _save(),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _MacdEditField(
                  fieldKey: const ValueKey('kline-edit-macd-slow'),
                  label: L10n.current.stockIndicatorMacdSlow,
                  controller: _slow,
                  onSubmitted: (_) => _save(),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _MacdEditField(
                  fieldKey: const ValueKey('kline-edit-macd-signal'),
                  label: L10n.current.stockIndicatorMacdSignal,
                  controller: _signal,
                  onSubmitted: (_) => _save(),
                ),
              ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              _error!,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: palette.downText),
            ),
          ],
        ],
      ),
      actions: [
        AppButton(
          L10n.current.commonCancel,
          variant: AppButtonVariant.secondary,
          onPressed: _saving ? null : () => Navigator.of(context).maybePop(),
        ),
        AppButton(L10n.current.commonSave, loading: _saving, onPressed: _save),
      ],
    );
  }
}

class _MacdEditField extends StatelessWidget {
  const _MacdEditField({
    required this.fieldKey,
    required this.label,
    required this.controller,
    required this.onSubmitted,
  });

  final Key fieldKey;
  final String label;
  final TextEditingController controller;
  final ValueChanged<String> onSubmitted;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: AppPalette.of(context).muted),
        ),
        const SizedBox(height: AppSpacing.xs),
        TextField(
          key: fieldKey,
          controller: controller,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          onSubmitted: onSubmitted,
          decoration: const InputDecoration(isDense: true),
        ),
      ],
    );
  }
}
