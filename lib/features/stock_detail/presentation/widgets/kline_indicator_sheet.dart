import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/tokens/tokens.dart';
import '../../../../l10n/l10n.dart';
import '../../application/kline_indicator_prefs.dart';
import '../../../../shared/widgets/app_sheet.dart';

/// 打开「指标参数」面板：MA 周期最多 4 条、MACD 快慢信号线，全局持久化。
Future<void> showKlineIndicatorSheet(
  BuildContext context,
  WidgetRef ref,
) async {
  final initial =
      ref.read(klineIndicatorSettingsProvider).valueOrNull ??
      KlineIndicatorSettings.defaults;
  await showAppSheet<void>(
    context: context,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
      ),
      child: KlineIndicatorSheet(
        initial: initial,
        onSave: (next) =>
            ref.read(klineIndicatorSettingsProvider.notifier).save(next),
      ),
    ),
  );
}

/// 指标参数编辑面板（独立可测试；保存成功后由调用方关闭）。
class KlineIndicatorSheet extends StatefulWidget {
  const KlineIndicatorSheet({
    super.key,
    required this.initial,
    required this.onSave,
  });

  final KlineIndicatorSettings initial;

  /// 保存回调：抛错时面板保持打开并提示。
  final Future<void> Function(KlineIndicatorSettings settings) onSave;

  @override
  State<KlineIndicatorSheet> createState() => _KlineIndicatorSheetState();
}

class _KlineIndicatorSheetState extends State<KlineIndicatorSheet> {
  late final List<TextEditingController> _ma = [
    for (var i = 0; i < 4; i++)
      TextEditingController(
        text: i < widget.initial.maPeriods.length
            ? '${widget.initial.maPeriods[i]}'
            : '',
      ),
  ];
  late final TextEditingController _fast = TextEditingController(
    text: '${widget.initial.macdFast}',
  );
  late final TextEditingController _slow = TextEditingController(
    text: '${widget.initial.macdSlow}',
  );
  late final TextEditingController _signal = TextEditingController(
    text: '${widget.initial.macdSignal}',
  );

  String Function()? _error;
  bool _saving = false;

  @override
  void dispose() {
    for (final controller in _ma) {
      controller.dispose();
    }
    _fast.dispose();
    _slow.dispose();
    _signal.dispose();
    super.dispose();
  }

  void _resetDefaults() {
    const defaults = KlineIndicatorSettings.defaults;
    for (var i = 0; i < _ma.length; i++) {
      _ma[i].text = i < defaults.maPeriods.length
          ? '${defaults.maPeriods[i]}'
          : '';
    }
    _fast.text = '${defaults.macdFast}';
    _slow.text = '${defaults.macdSlow}';
    _signal.text = '${defaults.macdSignal}';
    setState(() => _error = null);
  }

  Future<void> _save() async {
    final ma = <int>[];
    for (final controller in _ma) {
      final raw = controller.text.trim();
      if (raw.isEmpty) {
        continue;
      }
      final value = int.tryParse(raw);
      if (value == null) {
        setState(() => _error = () => L10n.current.stockIndicatorMaInteger);
        return;
      }
      if (ma.contains(value)) {
        setState(() => _error = () => L10n.current.stockIndicatorMaDuplicate);
        return;
      }
      ma.add(value);
    }
    final fast = int.tryParse(_fast.text.trim());
    final slow = int.tryParse(_slow.text.trim());
    final signal = int.tryParse(_signal.text.trim());
    if (ma.isEmpty) {
      setState(() => _error = () => L10n.current.stockIndicatorMaRequired);
      return;
    }
    if (fast == null || slow == null || signal == null) {
      setState(() => _error = () => L10n.current.stockIndicatorMacdInteger);
      return;
    }
    final next = KlineIndicatorSettings(
      maPeriods: ma,
      macdFast: fast,
      macdSlow: slow,
      macdSignal: signal,
    ).normalized();
    if (!next.isValid) {
      setState(() => _error = () => L10n.current.stockIndicatorRangeInvalid);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave(next);
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop();
    } on Object {
      if (!mounted) {
        return;
      }
      setState(() {
        _saving = false;
        _error = () => L10n.current.stockSaveFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            AppSheetTitle(
              title: L10n.current.stockIndicatorSheetTitle,
              subtitle: L10n.current.stockIndicatorSheetSubtitle,
            ),
            Text(
              L10n.current.stockIndicatorMaLabel,
              style: textTheme.labelMedium?.copyWith(color: palette.muted),
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                for (var i = 0; i < _ma.length; i++) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: TextField(
                      key: ValueKey('kline-ma-$i'),
                      controller: _ma[i],
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      decoration: const InputDecoration(
                        isDense: true,
                        hintText: 'MA',
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              L10n.current.stockIndicatorMacdLabel,
              style: textTheme.labelMedium?.copyWith(color: palette.muted),
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                Expanded(
                  child: _MacdField(
                    fieldKey: const ValueKey('kline-macd-fast'),
                    controller: _fast,
                    label: L10n.current.stockIndicatorMacdFast,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _MacdField(
                    fieldKey: const ValueKey('kline-macd-slow'),
                    controller: _slow,
                    label: L10n.current.stockIndicatorMacdSlow,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _MacdField(
                    fieldKey: const ValueKey('kline-macd-signal'),
                    controller: _signal,
                    label: L10n.current.stockIndicatorMacdSignal,
                  ),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                _error!.call(),
                style: textTheme.bodySmall?.copyWith(color: palette.downText),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                TextButton(
                  onPressed: _saving ? null : _resetDefaults,
                  child: Text(L10n.current.stockIndicatorRestoreDefaults),
                ),
                const Spacer(),
                TextButton(
                  onPressed: _saving
                      ? null
                      : () => Navigator.of(context).maybePop(),
                  child: Text(L10n.current.commonCancel),
                ),
                const SizedBox(width: AppSpacing.sm),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(
                    _saving
                        ? L10n.current.stockSaving
                        : L10n.current.commonSave,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MacdField extends StatelessWidget {
  const _MacdField({
    required this.fieldKey,
    required this.controller,
    required this.label,
  });

  final Key fieldKey;
  final TextEditingController controller;
  final String label;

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
          decoration: const InputDecoration(isDense: true),
        ),
      ],
    );
  }
}
