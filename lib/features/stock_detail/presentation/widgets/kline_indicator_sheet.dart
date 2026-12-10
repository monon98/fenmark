import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/tokens/tokens.dart';
import '../../application/kline_indicator_prefs.dart';

/// 打开「指标参数」面板：MA 周期最多 4 条、MACD 快慢信号线，全局持久化。
Future<void> showKlineIndicatorSheet(
  BuildContext context,
  WidgetRef ref,
) async {
  final initial =
      ref.read(klineIndicatorSettingsProvider).valueOrNull ??
      KlineIndicatorSettings.defaults;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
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

  String? _error;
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
        setState(() => _error = 'MA 周期必须是整数');
        return;
      }
      if (ma.contains(value)) {
        setState(() => _error = 'MA 周期不能重复');
        return;
      }
      ma.add(value);
    }
    final fast = int.tryParse(_fast.text.trim());
    final slow = int.tryParse(_slow.text.trim());
    final signal = int.tryParse(_signal.text.trim());
    if (ma.isEmpty) {
      setState(() => _error = '至少保留一条 MA 周期');
      return;
    }
    if (fast == null || slow == null || signal == null) {
      setState(() => _error = 'MACD 参数必须是整数');
      return;
    }
    final next = KlineIndicatorSettings(
      maPeriods: ma,
      macdFast: fast,
      macdSlow: slow,
      macdSignal: signal,
    ).normalized();
    if (!next.isValid) {
      setState(
        () => _error = '范围：MA 2–250；MACD 快线 2–100、慢线需大于快线且 ≤200、信号 1–100',
      );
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
        _error = '保存失败，请重试';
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
            Text(
              '指标参数',
              style: textTheme.titleMedium?.copyWith(
                color: palette.text,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              '全局生效：保存后详情页与全屏 K 线共用；留空的 MA 槽位不显示。',
              style: textTheme.bodySmall?.copyWith(color: palette.muted),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              '均线周期（MA）',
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
              'MACD 参数',
              style: textTheme.labelMedium?.copyWith(color: palette.muted),
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                Expanded(
                  child: _MacdField(
                    fieldKey: const ValueKey('kline-macd-fast'),
                    controller: _fast,
                    label: '快线',
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _MacdField(
                    fieldKey: const ValueKey('kline-macd-slow'),
                    controller: _slow,
                    label: '慢线',
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _MacdField(
                    fieldKey: const ValueKey('kline-macd-signal'),
                    controller: _signal,
                    label: '信号',
                  ),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                _error!,
                style: textTheme.bodySmall?.copyWith(color: palette.down),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                TextButton(
                  onPressed: _saving ? null : _resetDefaults,
                  child: const Text('恢复默认'),
                ),
                const Spacer(),
                TextButton(
                  onPressed: _saving
                      ? null
                      : () => Navigator.of(context).maybePop(),
                  child: const Text('取消'),
                ),
                const SizedBox(width: AppSpacing.sm),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(_saving ? '保存中…' : '保存'),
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
